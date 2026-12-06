DISK_METADATA = {
    ["stack_size"]=true,
    ["size"]=true,
    ["periph"]=true
}

-- Need to make a way to change this later
INPUT_PERIPHERAL = "minecraft:barrel_4"

-- Can't move from these containers to containers on modems
PERIPHS_TO_IGNORE = {
    ["left"]=true, ["right"]=true,
    ["up"]=true, ["down"]=true,
    ["front"]=true,["back"]=true
}

CACHE_FOLDER = "/tad/cache/"

---@param str string
---@return boolean
function IsInt(str)
    return str:match("^%d+$") ~= nil
end

---@param str string
---@return string, string
function GetParts(str)
    return str:match("^(.*)_(.*)$")
end

---@param str string|integer
---@return integer
function SafeToInt(str)
    local num = tonumber(str)
    -- If num can't be converted, return 0
    -- Otherwise if num is a float, truncate with bitwise
    if not num then num = 0
    elseif num % 1 ~= 0 then num = bit.bor(num, 0) end
    return num
end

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
        local disk_header = string.format("%s - %d %s - %d items", diskId, slot_size, "slots", total_items)
        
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