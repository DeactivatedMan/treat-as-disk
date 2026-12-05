function IsInt(str)
    return str:match("^%d+$") ~= nil
end

function GetParts(str)
    return str:match("^(.*)_(.*)$")
end