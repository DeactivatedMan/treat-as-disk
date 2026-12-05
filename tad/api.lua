dofile("tad/disk_mgmt.lua")
dofile("tad/common.lua")

-- All functions return a true/false success value
-- Any value with "optional" at the start, as the name suggests, is optional

function Reload()
    print("TAD: Reloading TAD...")
    local success = ReloadDisks()
    if success then print("TAD: Reloaded!")
    else print("TAD Error: Reload failed because data could not be set!") end
    return success
end

function Lsblk(optionalDiskId)
    local data = GetData()
    if not data then
        print("TAD Error: Cannot list without data.json!")
        return false
    end

    if optionalDiskId then -- Kinda janky but it works perfectly
        if data[optionalDiskId] then
            data = {[optionalDiskId]=data[optionalDiskId]}
        else
            print('TAD Error: Disk ID "' .. optionalDiskId .. '" not found!')
            return false
        end
    end

    PrintLsblkStyle(data)
    return true
end

function AddPartition(diskId, partId, size, optionalRule)
    --region Validation
    -- Why is validation so tedious...
    size = SafeToInt(size)
    if not diskId or not partId then
        print("TAD Error: Needs both a Disk ID and Partition ID!")
        return false
    elseif not size or size < 1 then
        print("TAD Error: Invalid size!")
        return false
    end

    if not optionalRule then optionalRule = "*" end

    local data = GetData()
    if not data then
        print("TAD Error: Cannot add partitions without data.json!")
        return false
    end

    local diskData = data[diskId]
    if not diskData then
        print('TAD Error: Disk ID "' .. diskId .. '" not found!')
        return false
    elseif diskData[partId] then
        print('TAD Error: Partition ID "' .. partId .. '" already exists on this disk!')
        return false
    end

    local diskSize = diskData["size"]
    if not diskSize then
        print("TAD Error: Disk does not have size data!")
        return false
    elseif size > diskSize then
        print("TAD Error: Disk too small, only " .. diskSize .. " available on disk!")
        return false
    end
    --endregion Validation

    --region Lots of checking

    -- Check if there's available space at the start
    -- Otherwise, check if there's available between existing partitions
    -- Otherwise, check if there's available space at the end
    -- Otherwise, error

    local startAt = nil

    -- Get all existing partitions
    local partitions = {}
    for k,v in pairs(diskData) do
        if k ~= "size" and k ~= "stack_size" then
            table.insert(partitions, {id=k, starts=v.starts, size=v.size})
        end
    end

    -- Sort by starting index
    table.sort(partitions, function (a,b)
        return a.starts < b.starts
    end)

    -- If no existing partitions, just put at start
    if #partitions == 0 then
        startAt = 1
        goto SAVE_NEW_PARTITION
    end

    -- Check if there's space before the first partition
    if partitions[1].starts > 1 then
        local gap = partitions[1].starts - 1
        if size <= gap then
            startAt = 1
            goto SAVE_NEW_PARTITION
        end
    end

    -- Check for gaps between partitions
    for i=1, #partitions-1 do
        local currEnd = partitions[i].starts + partitions[i].size
        local nextStart = partitions[i+1].starts
        local gapSize = nextStart - currEnd

        if size <= gapSize then
            startAt = currEnd
            goto SAVE_NEW_PARTITION
        end
    end

    -- Check if there's space after the last partition
    if true then -- Goto made me do it
        local last = partitions[#partitions]
        local lastEnd = last.starts + last.size
        local remainingSpace = diskSize - lastEnd + 1

        if size <= remainingSpace then startAt = lastEnd end
    end
    --endregion Lots of checking

    if not startAt then
        print("TAD Error: No available space on disk for a partition of size " .. size .. " slots!")
        return false
    end

    ::SAVE_NEW_PARTITION::
    diskData[partId] = {
        ["rule"] = optionalRule,
        ["size"] = size,
        ["starts"] = startAt
    }
    data[diskId] = diskData
    local success = SetData(data)
    if success then print('TAD: Partition of label "'..partId..'" and size '..size..' added to disk "'..diskId..'"!')
    else print("TAD Error: Failed to save new data!") end
    return success
end

function DeletePartition(diskId, partId)
    if not diskId or not partId then
        print("TAD Error: Needs both a Disk ID and Partition ID!")
        return false
    end

    local data = GetData()
    if not data then
        print("TAD Error: Cannot delete partitions without data.json!")
        return false
    end

    local diskData = data[diskId]
    if not diskData then
        print('TAD Error: Disk ID "' .. diskId .. '" not found!')
        return false
    elseif not diskData[partId] then
        print('TAD Error: Partition ID "' .. partId .. '" does not exist on this disk!')
        return false
    end

    diskData[partId] = nil
    data[diskId] = diskData
    local success = SetData(data)
    if success then print('TAD: Partition of label "'..partId..'" removed from disk "'..diskId..'"!')
    else print("TAD Error: Failed to save new data!") end
    return success
end