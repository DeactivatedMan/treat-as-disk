DISK_METADATA = {
    ["stack_size"]=true,
    ["size"]=true,
    ["periph"]=true
}

-- Need to make a way to change this later
INPUT_PERIPHERAL = "minecraft:barrel_4"
OUTPUT_PERIPHERAL = "minecraft:barrel_5"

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

---@param tbl table
---@param optionalToIgnore table|nil
---@return table
function GetKeys(tbl, optionalToIgnore)
    if not tbl then return {} end
    local keys = {}; optionalToIgnore = optionalToIgnore or {}
    for k,_ in pairs(tbl) do
        if not optionalToIgnore[k] then table.insert(keys,k) end
    end
    return keys
end

---@param str string|integer|nil
---@return integer
function SafeToInt(str)
    if not str then return 0 end
    local num = tonumber(str)
    -- If num can't be converted, return 0
    -- Otherwise if num is a float, truncate with bitwise
    if not num then num = 0
    elseif num % 1 ~= 0 then num = bit.bor(num, 0) end
    return num
end

--- I cba to keep writing this over and over again<br>
--- If str is nil, won't print anything<br><br>
--- Print("TAD Error: {str}!")
---@param str string|nil
function PrintAsError(str)
    if str and str ~= "" then print("TAD Error: "..str.."!") end
end