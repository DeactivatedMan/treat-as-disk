dofile("tad/common.lua")

--region data.json
local dataPath = "tad/data.json"
---@param optionalPath string|nil
---@return table|nil
function GetData(optionalPath)
    if not optionalPath then optionalPath = dataPath end

    -- If the file doesn't exist, create it with "{}" contents
    if not fs.exists(optionalPath) then
        -- Ensure the parent directory exists
        local dir = fs.getDir(optionalPath)
        if dir ~= "" and not fs.exists(dir) then
            fs.makeDir(dir)
        end

        local file = fs.open(optionalPath, "w")
        if not file then
            print('TAD Error: Could not create file "'..optionalPath..'"!')
            return nil
        end
        file.write("{}")
        file.close()
        return {} -- Known empty
    end

    local file = io.open(optionalPath, "r")
    if not file then
        print('TAD Error: Could not open file "'..optionalPath..'"!')
        return nil
    end
    local content = file:read("*a")
    file:close()
    if content == "" then content = "{}" end -- If someone cleared data.json

    return textutils.unserialiseJSON(content)
end

---@param data table
---@param optionalPath string|nil
---@return boolean
function SetData(data, optionalPath)
    if not optionalPath then optionalPath = dataPath end
    local str = textutils.serialiseJSON(data)

    local file = fs.open(optionalPath, "w")
    if not file then
        print('TAD Error: Could not open file "'..optionalPath..'"!')
        return false
    end

    file.write(str)
    file.close()
    return true
end
--endregion data.json

local function shouldForceLimit(periph)
    return periph:match("^minecraft:") or periph:match("^create:")
end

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
        if not diskPeriph then
            print("Disk peripheral not found!")
        else
            local diskCache = {}

            for slot, item in pairs(diskPeriph.list()) do
                if diskCache[item.name] then table.insert(diskCache[item.name], slot)
                else diskCache[item.name] = {slot} end
            end

            local success = SetData(diskCache, CACHE_FOLDER..diskId)
            if not success then
                print('TAD Error: Cache save failed for disk "'..diskId..'"!')
                if not optionalSkipFails then return false end
            end
        end
    end
    return true
end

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

---@param periph string
---@return string
function DiskIdFromPeriph(periph)
    -- Example 1: "minecraft:barrel_0" -> "minecraft:barrel", "0"
    -- Example 2: "storagedrawers:standard_drawers_1_0" -> "storagedrawers:standard_drawers_1", "0"
    local tempId, index = GetParts(periph)

    -- Example 1: "minecraft:barrel" -> "minecraft:barrel", nil
    -- Example 2: "storagedrawers:standard_drawers_1" -> "storagedrawers:standard_drawers", "1"
    local itemId, secondIdx = GetParts(tempId)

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