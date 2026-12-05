dofile("tad/disk_mgmt.lua")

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
    if #args == 1 then -- List all disks and partitions
        
        return
    else -- List the partitions of a single disk
        print("TAD Error: Not implemented!")
        return
    end
end


print('TAD: Unknown command "tad '..args[1]..'"')