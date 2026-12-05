dofile("tad/disk_mgmt.lua")
dofile("tad/printing.lua")

local args = {...}

if #args == 0 or args[1] == "help" then
    print([[
tad reload - Reloads TAD, rechecks peripherals
tad list - List all disks and partitions
tad part add DISK_ID SLOTS PRIORITY - Makes a new partition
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
    print("TAD: Reloading TAD...")
    Reload()
    return
elseif args[1] == "list" then
    local data = GetData()
    if not data then
        print("TAD Error: Cannot list without data.json!")
        return
    end

    if #args == 2 then -- If user specifies a specific DiskID, remove everything else
        local key = args[2]
        if key and data[key] then
            data = {[key]=data[key]}
        else
            print('TAD Error: Disk ID "' .. key .. '" not found!')
            return
        end
    end

    PrintLsblkStyle(data)
    return
end


print('TAD: Unknown command "tad '..args[1]..'"')