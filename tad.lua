dofile("tad/api.lua")

local args = {...}

if #args == 0 or args[1] == "help" then
    print([[
tad reload - Reloads TAD, rechecks peripherals
tad list - List all disks and partitions
tad part add DISK_ID LABEL SLOTS - Makes a new partition
tad part delete DISK_ID PART_ID - Deletes a partition
tad part resize DISK_ID PART_ID SLOTS - Resizes an partition
tad list DISK_ID - Lists all partitions on disk
tad rule set DISK_ID PART_ID REGEX - Sets the partition's rule
tad rule clear DISK_ID PART_ID - Resets to accepting everything
tad input - Inputs all items from the left storage
tad output STRING COUNT - Outputs set amount into the right storage
tad search STRING - Logs all locations with matches]])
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
        print("TAD Error: Not enough arguments!")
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
    if #args < 4 then
        print("TAD Error: Not enough arguments!")
        return
    elseif args[2] == "clear" then args[5] = "*" end

    SetRule(args[3], args[4], args[5])
    return
elseif args[1] == "input" then
    InputItems()
    return
elseif args[1] == "search" then
    SearchItems(args[2])
    return
elseif args[1] == "output" then
    SearchItems(args[2], args[3])
    return
end


print('TAD: Unknown command "tad '..args[1]..'"')