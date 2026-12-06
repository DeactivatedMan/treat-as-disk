dofile("tad/common.lua")

--region data.json
local dataPath = "tad/data.json"
--- Gets the JSON data in a file<br>
--- Defaults to data.json if optionalPath nil
---@param optionalPath string|nil
---@return table|nil
function GetData(optionalPath)
    if not optionalPath then optionalPath = dataPath end
    if fs.isDir(optionalPath) then return nil end

    -- If the file doesn't exist, create it with "{}" contents
    if not fs.exists(optionalPath) then
        -- Ensure the parent directory exists
        local dir = fs.getDir(optionalPath)
        if dir ~= "" and not fs.exists(dir) then
            fs.makeDir(dir)
        end

        local file = fs.open(optionalPath, "w")
        if not file then
            PrintAsError('Could not create file "'..optionalPath..'"')
            return nil
        end
        file.write("{}")
        file.close()
        return {} -- Known empty
    end

    local file = io.open(optionalPath, "r")
    if not file then
        PrintAsError('Could not open file "'..optionalPath..'"')
        return nil
    end
    local content = file:read("*a")
    file:close()
    if content == "" then content = "{}" end -- If someone cleared data.json

    return textutils.unserialiseJSON(content)
end

--- Sets the JSON data in a file<br>
--- Defaults to data.json if optionalPath nil
---@param data table
---@param optionalPath string|nil
---@return boolean
function SetData(data, optionalPath)
    if not optionalPath then optionalPath = dataPath end
    local str = textutils.serialiseJSON(data)

    local file = fs.open(optionalPath, "w")
    if not file then
        PrintAsError('Could not open file "'..optionalPath..'"')
        return false
    end

    file.write(str)
    file.close()
    return true
end
--endregion data.json

--region Reload / Recache

--- Internal, used by ReloadDisks() function
---@param periph string
---@return boolean
---@private
local function shouldForceLimit(periph)
    return periph:match("^minecraft:") or periph:match("^create:")
end
--- Goes through all connected peripherals and checks for new containers<br>
--- All new containers are added to data.json
---@return boolean
function ReloadDisks()
    -- Needs to:
    -- Loop through all peripherals
    -- Check each peripheral for if it's storage
    -- Convert peripheral ID to disk ID
    -- Store in data.json as a blank dict if not already stored

    -- Later need to add a check for if a disk isn't in peripheral.getNames() but is in data.json

    local data = GetData()
    if not data then print("TAD Error: Reload failed because data is nil!"); return false end

    for _, periph in ipairs(peripheral.getNames()) do
        if not periph or PERIPHS_TO_IGNORE[periph] or periph == INPUT_PERIPHERAL then goto RELOAD_CONTINUE end

        -- Check if storage, skip if not
        if not peripheral.hasType(periph, "inventory") then goto RELOAD_CONTINUE end

        -- Convert to a disk ID
        local diskId = DiskIdFromPeriph(periph)
        if diskId == "" then goto RELOAD_CONTINUE end

        -- Get peripheral
        local disk = peripheral.wrap(periph)
        if not disk then goto RELOAD_CONTINUE end

        -- Get total number of slots
        local slot_size = 0
        if disk.size then slot_size = disk.size() end
        
        -- Get the stack size, which for some reason is bugged at 99 for Minecraft and Create
        local stack_size = 64
        if disk.getItemLimit and not shouldForceLimit(periph) then stack_size = disk.getItemLimit(2) end

        
        -- Check if diskId is in the data dictionary, add a new dictionary under diskId if not
        if data then
            -- If not in the data dictionary, add a new item with metadata
            if not data[diskId] then
                data[diskId] = {["size"]=slot_size,["stack_size"]=stack_size,["periph"]=periph}
            else -- If already in the dictionary, update the size and stack size values
                local prevData = data[diskId]
                prevData["size"] = slot_size
                prevData["stack_size"] = stack_size
                data[diskId] = prevData
            end
        end

        ::RELOAD_CONTINUE::
    end

    return SetData(data)
end

--- Goes through all disks in data.json, gets a list of all items, and rewrites it all to cache<br>
--- If SkipFails is nil/false, recaching will stop if it SetData() fails
---@param optionalSkipFails boolean|nil
---@return boolean
function RecacheDisks(optionalSkipFails)
    -- Loop through every disk
    -- Get list of all items
    -- Rewrite the cache
    local data = GetData()
    if not data then print("TAD Error: Recache failed because data is nil!"); return false end

    for diskId, diskData in pairs(data) do
        local diskPeriph = diskData["periph"] and peripheral.wrap(diskData["periph"])
        if not diskPeriph then PrintAsError("Disk peripheral not found")
        else
            local diskCache = {}

            for slot, item in pairs(diskPeriph.list()) do
                if diskCache[item.name] then table.insert(diskCache[item.name], slot)
                else diskCache[item.name] = {slot} end
            end

            local success = SetData(diskCache, CACHE_FOLDER..diskId)
            if not success then
                PrintAsError('Cache save failed for disk "'..diskId..'"')
                if not optionalSkipFails then return false end
            end
        end
    end
    return true
end
--endregion Reload / Recache

--region DiskIdFromPeriph
local presetNames = {
    ["minecraft:barrel"]="bar",
    ["minecraft:chest"]="cst",
    ["minecraft:trapped_chest"]="tcs",
    ["minecraft:shulker_box"]="box",
    ["create:item_vault"]="civ",
    ["sophisticatedbackpacks:backpack"]="sbp",
    ["sophisticatedstorage:barrel"]="sbr",
    ["sophisticatedstorage:shulker_box"]="sbx",
    ["storagedrawers:standard_drawers"]="sds"
}

--- Internal, splits a string at the underscore
---@param str string
---@return string, string
---@private
local function getParts(str)
    return str:match("^(.*)_(.*)$")
end

--- Converts the inputted peripheral name to a DiskId<br>
--- Example 1: "minecraft:barrel_0" -> "bar0"<br>
--- Example 2: "storagedrawers:standard_drawers_1_0" -> "1sds0"
---@param periph string
---@return string
function DiskIdFromPeriph(periph)
    -- Example 1: "minecraft:barrel_0" -> "minecraft:barrel", "0"
    -- Example 2: "storagedrawers:standard_drawers_1_0" -> "storagedrawers:standard_drawers_1", "0"
    local tempId, index = getParts(periph)

    -- Example 1: "minecraft:barrel" -> "minecraft:barrel", nil
    -- Example 2: "storagedrawers:standard_drawers_1" -> "storagedrawers:standard_drawers", "1"
    local itemId, secondIdx = getParts(tempId)

    -- If there isn't a second index (usually isn't but storagedrawers is weird)
    if not secondIdx or not IsInt(secondIdx) then
        itemId = tempId -- Runs only when there is one integer at the end
        secondIdx = ""
    end

    local presetName = presetNames[itemId]
    if not presetName then -- Cba to implement non-presets, can implement it later
        print(periph .. " is not a preset! Non-presets aren't implemented yet")
        return ""
    end

    return secondIdx .. presetName .. index
end
--endregion DiskIdFromPeriph

--- Shows disk(s) and all it's partitions in a format similar to the "lsblk" Linux command<br>
--- Requires a table formatted like data.json
---@param data table
function PrintLsblkStyle(data)
    -- Loops through each disk
    for diskId, disk_content in pairs(data) do
        -- Default fallbacks if metadata isn't set yet
        local slot_size = disk_content.size or 0
        local stack_size = disk_content.stack_size or 64
        local total_items = slot_size * stack_size

        -- Collect all partition names
        local partition_keys = {}
        for k, _ in pairs(disk_content) do
            if not DISK_METADATA[k] then -- Disk metadata
                table.insert(partition_keys, k)
            end
        end

        -- Format the main disk header line
        local disk_header = string.format("%s - %d slots - %d items", diskId, slot_size, total_items)

        print(disk_header)
        if #partition_keys > 0 then -- Loops through every partition in this disk
            for i, part_name in ipairs(partition_keys) do
                local part_info = disk_content[part_name]
                -- Branch formatting for tree view
                local branch_char = (i == #partition_keys) and "└─" or "├─"
                print(branch_char .. part_name .. " - " .. part_info.size .. " slots - " .. part_info.rule)
            end
        end
    end
end

--- Returns true when any of the validations are true<br>
--- Format: {["Error message here"]=statement_here}
---@param toValidate table
---@return boolean
function BulkValidate(toValidate)
    for message,value in pairs(toValidate) do
        if value then
            PrintAsError(message)
            return true
        end
    end
    return false
end

--- Gets and validates the diskData for the provided diskId, returns an empty table if unavailable
--- optionalErrorMsgs is just an array:
--- {  dataMissingMessage, diskDataMissingMessage }
---@param diskId string
---@param optionalErrorMsgs table|nil
---@return table|nil, table|nil
function GetDiskData(diskId, optionalErrorMsgs)
    if not optionalErrorMsgs then optionalErrorMsgs = {} end

    if not diskId then
        PrintAsError("Needs a Disk ID")
        return nil, nil
    end

    local data = GetData()
    if not data then
        PrintAsError(optionalErrorMsgs[1])
        return nil, nil
    end

    local diskData = data[diskId]
    if not diskData then
        PrintAsError(optionalErrorMsgs[2])
        return nil, nil
    else return diskData, data end
end