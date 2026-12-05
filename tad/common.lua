function IsInt(str)
    return str:match("^%d+$") ~= nil
end

function GetParts(str)
    return str:match("^(.*)_(.*)$")
end

function SafeToInt(str)
    local num = tonumber(str)
    if not num then num = 0 end
    return num
end