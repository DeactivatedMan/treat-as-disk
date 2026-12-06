dofile("tad/api.lua")
dofile("tad/common.lua")

local args = {...}

if #args == 0 or args[1] == "help" then
    print("Read the readme.md for commands!")
    return
end

if args[1] == "reload" then
    Reload()
    return
elseif args[1] == "recache" then
    Recache()
    return
elseif args[1] == "l" or args[1] == "list" then
    Lsblk(args[2])
    return
elseif args[1] == "p" or args[1] == "part" then
    if #args < 4 then
        PrintAsError("Not enough arguments")
        return
    end

    if args[2] == "add" then
        AddPartition(args[3], args[4], args[5])
        return
    elseif args[2] == "rm" or args[2] == "delete" or args[2] == "remove" then
        DeletePartition(args[3], args[4])
        return
    elseif args[2] == "res" or args[2] == "resize" then
        ResizePartition(args[3], args[4], args[5])
        return
    end
elseif args[1] == "r" or args[1] == "rule" then
    local valid = {
        set=true,
        clear=true,
        reset=true
    }
    if #args < 4 then
        PrintAsError("Not enough arguments")
        return
    elseif valid[args[2]] then
        SetRule(args[3], args[4], args[5])
        return
    end
elseif args[1] == "input" then
    InputItems()
    return
elseif args[1] == "search" then
    SearchItems(args[2])
    return
elseif args[1] == "output" then
    SearchItems(args[2], args[3])
    return
elseif args[1] == "m" or args[1] == "meta" then
    LogMetadataFor(args[2])
    return
end


print('TAD: Unknown  "tad '..table.concat(args, " ")..'"')