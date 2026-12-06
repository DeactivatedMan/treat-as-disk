dofile("tad/disk_mgmt.lua")
dofile("tad/common.lua")

-- All functions return a true/false success value
-- Any value with "optional" at the start, as the name suggests, is optional

--- Goes through all connected peripherals and checks for new containers<br>
--- All new containers are added to data.json<br><br>
--- Literally just a wrapper for disk_mgmt.lua's ReloadDisks()
---@return boolean
function Reload()
    print("TAD: Reloading TAD...")
    local success = ReloadDisks()
    if success then print("TAD: Reloaded!")
    else print("TAD Error: Reload failed because data could not be set!") end
    return success
end

--- Shows disk(s) and all it's partitions in a format similar to the "lsblk" Linux command<br>
--- Can input an optional diskId to just show the partitions of that disk<br><br>
--- Pretty much just a wrapper for disk_mgmt.lua's PrintLsblkStyle()
---@param optionalDiskId string|nil
---@return boolean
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

--- Shows non-parition information for the inputted disk
---@param diskId string
---@return boolean
function LogMetadataFor(diskId)
    if not diskId then
        print("TAD Error: Invalid diskId!")
        return false
    end

    local data = GetData()
    if not data then
        print("TAD Error: Cannot list without data.json!")
        return false
    end

    local diskData = data[diskId]
    if not diskData then
        print("TAD Error: Invalid diskId!")
        return false
    end
    -- "%s - %d slots - %d items"
    print(string.format([[

    DiskID: %s
    Peripheral: %s
    Slots: %d
    Stack Size: %d]],
    diskId, diskData["periph"], diskData["size"], diskData["stack_size"]))

    return true
end

--- Goes through all disks in data.json, gets a list of all items, and rewrites it all to cache<br>
--- If SkipFails is nil/false, recaching will stop if it SetData() fails<br><br>
--- Literally just a wrapper for disk_mgmt.lua's RecacheDisks()
---@param optionalSkipFails boolean|nil
---@return boolean
function Recache(optionalSkipFails)
    print("TAD: Recaching")
    local success = RecacheDisks(optionalSkipFails)
    if success then print("TAD: Recached disks!")
    else print("TAD Error: Could not recache disks!") end
    return true
end

--region Partitions

---@param diskId string
---@param partId string
---@param size string|integer
---@param optionalRule string|nil
---@return boolean
function AddPartition(diskId, partId, size, optionalRule)
    --region Validation
    size = SafeToInt(size)
    if BulkValidate({
        ["Needs a Disk ID"]=not diskId,
        ["Needs a Partition ID"]=not partId,
        ["Invalid Size"]=not size or size < 1,
    }) then return false
    elseif not optionalRule then optionalRule = "*" end

    local data = GetData()
    if not data then
        print("TAD Error: Cannot add partitions without data.json!")
        return false
    end

    local diskData = data[diskId]
    if BulkValidate({
        ['Disk "' .. diskId .. '" not found']=not diskData,
        ['Partition "' .. partId .. '" already exists on this disk!']=diskData[partId],
    }) then return false end

    local diskSize = diskData["size"]
    if BulkValidate({
        ["Disk does not have size data"]=not diskSize,
        ['Disk too small, only " .. diskSize .. " slots available on disk']=size > diskSize,
    }) then return false end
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
        if not DISK_METADATA[k] then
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
        print("TAD Error: No available space on disk for a partition of " .. size .. " slots!")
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
    if success then print('TAD: Added partition "'..partId..'" of '..size..' slots to disk "'..diskId..'"!')
    else print("TAD Error: Failed to save new data!") end
    return success
end

---@param diskId string
---@param partId string
---@return boolean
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
        print('TAD Error: Disk "' .. diskId .. '" not found!')
        return false
    elseif not diskData[partId] then
        print('TAD Error: Partition "' .. partId .. '" does not exist on this disk!')
        return false
    end

    diskData[partId] = nil
    data[diskId] = diskData
    local success = SetData(data)
    if success then print('TAD: Removed partition "'..partId..'" from disk "'..diskId..'"!')
    else print("TAD Error: Failed to save new data!") end
    return success
end

---@param diskId string
---@param partId string
---@param size string|integer
---@return boolean
function ResizePartition(diskId, partId, size)
    --region Validation
    size = SafeToInt(size)
    if not diskId or not partId then
        print("TAD Error: Needs both a Disk ID and Partition ID!")
        return false
    elseif not size or size < 1 then
        print("TAD Error: Invalid size!")
        return false
    end

    local data = GetData()
    if not data then
        print("TAD Error: Cannot add partitions without data.json!")
        return false
    end

    local diskData = data[diskId]
    if not diskData then
        print('TAD Error: Disk "' .. diskId .. '" not found!')
        return false
    elseif not diskData[partId] then
        print('TAD Error: Partition "' .. partId .. '" does not exist on this disk!')
        return false
    elseif diskData["size"] < size then
        print("TAD Error: Disk is too small!")
        return false
    end
    --endregion Validation

    local partData = diskData[partId]
    if partData.size > size then -- Can always lower the size of a partition
        partData.size = size
    else -- Need to check if there's space on either end to resize
        local diskSize = diskData["size"]

        local partitions = {}
        for k,v in pairs(diskData) do
            if not DISK_METADATA[k] then
                table.insert(partitions, {id=k, starts=v.starts, size=v.size})
            end
        end

        table.sort(partitions, function(a,b)
            return a.starts < b.starts
        end)

        -- Find neighbouring boundaries
        local prevEnd = 1
        local nextStart = diskSize+1

        for i,p in ipairs(partitions) do
            if p.id == partId then
                if i > 1 then prevEnd = partitions[i-1].starts + partitions[i-1].size end
                if i < #partitions then nextStart = partitions[i+1].starts end
                break
            end
        end

        local currEnd = partData.starts + partData.size

        -- Check ability to expand forward
        local maxFwdSize = nextStart - partData.starts
        if size <= maxFwdSize then partData.size = size
        -- Check ability to expand backward
        elseif partData.starts > prevEnd and size <= (currEnd - prevEnd) then
            partData.starts = currEnd - size
            partData.size = size
        else
            print('TAD Error: Not enough space to resize partition "'..partId..'" to '..size..' slots!')
            return false
        end
    end

    diskData[partId] = partData
    data[diskId] = diskData
    local success = SetData(data)
    if success then print('TAD: Resized partition "'..partId..'" of disk "'..diskId..'" to '..size..' slots!')
    else print("TAD Error: Failed to save new data!") end
    return success
end

--endregion Partitions

---@param diskId string
---@param partId string
---@param optionalRule string|nil
---@return boolean
function SetRule(diskId, partId, optionalRule)
    --region Validation
    if not diskId or not partId then
        print("TAD Error: Needs both a Disk ID and Partition ID!")
        return false
    elseif not optionalRule then optionalRule = "*" end

    local data = GetData()
    if not data then
        print("TAD Error: Cannot add partitions without data.json!")
        return false
    end

    local diskData = data[diskId]
    if not diskData then
        print('TAD Error: Disk "' .. diskId .. '" not found!')
        return false
    elseif not diskData[partId] then
        print('TAD Error: Partition "' .. partId .. '" does not exist on this disk!')
        return false
    end
    --endregion Validation

    local partData = diskData[partId]
    partData.rule = optionalRule
    diskData[partId] = partData
    data[diskId] = diskData

    local success = SetData(data)
    if success then print('TAD: Rule of partition "'..partId..'" of disk "'..diskId..'" changed to: '..optionalRule)
    else print("TAD Error: Failed to save new data!") end
    return success
end

--- Takes all the items from INPUT_PERIPHERAL and puts them in connected disks
---@return boolean
function InputItems()
    local inPeriph = peripheral.wrap(INPUT_PERIPHERAL)
    if not inPeriph or not peripheral.hasType(inPeriph, "inventory") then
        print("TAD Error: Invalid input container!")
        return false
    end

    local data = GetData()
    if not data then
        print("TAD Error: Cannot add partitions without data.json!")
        return false
    end

    local rawList = inPeriph.list()
    local betterList = {}
    local sigToIndex = {}

    -- Make an optimised list of every item in the input container
    for slot, item in pairs(rawList) do
        local stringsList = { item.name } -- Always includes the ItemID

        -- Get NBT details like custom name, enchantments, etc
        local details = inPeriph.getItemDetail(slot)
        if not details then goto INPUT_BETTERLIST_CONTINUE end

        if details.displayName then
            table.insert(stringsList, details.displayName)
        end

        if details.enchantments then
            for _, ench in ipairs(details.enchantments) do
                if ench.name then table.insert(stringsList, ench.name) end
            end
        end

        if details.effects then
            for _, eff in ipairs(details.effects) do
                if eff.name then table.insert(stringsList, eff.name) end
            end
        end

        -- Make a new signature for this item's stringsList
        local sig = table.concat(stringsList, "|")
        if sigToIndex[sig] then
            -- If item already exists in betterList then update count and append slot
            local idx = sigToIndex[sig]
            betterList[idx].count = betterList[idx].count + item.count
            table.insert(betterList[idx].slots, slot)
        else
            -- If item doesn't already exist then add it to both lists
            local idx = #betterList +1
            betterList[idx] = {
                ["itemId"] = item.name,
                ["count"] = item.count,
                ["strings"] = stringsList,
                ["slots"] = { slot }
            }
            sigToIndex[sig] = idx
        end

        ::INPUT_BETTERLIST_CONTINUE::
    end

    -- Loop through every disk
    for diskId, diskData in pairs(data) do
        local diskPeriph = diskData["periph"] and peripheral.wrap(diskData["periph"])
        if not diskPeriph then
            print("Disk peripheral not found!")
            goto INPUT_DISK_CONTINUE
        end

        -- Load disk cache
        local diskCache = GetData(CACHE_FOLDER..diskId)
        if not diskCache then diskCache = {} end

        -- Fast method, tries pushing to existing cached slots for known itemIDs
        for i=#betterList, 1, -1 do
            local itemData = betterList[i]
            local cachedSlots = diskCache[itemData.itemId]

            if cachedSlots then -- Loop through all cached slots under the same itemID
                for _, targetSlot in ipairs(cachedSlots) do
                    if itemData.count <= 0 then break end

                    -- Loop through all slots for this item
                    for _, sourceSlot in ipairs(itemData.slots) do
                        if itemData.count <= 0 then break end

                        local transferred = peripheral.call(INPUT_PERIPHERAL, "pushItems", diskData["periph"], sourceSlot, 9999, targetSlot) or 0
                        if transferred > 0 then itemData.count = itemData.count - transferred end
                    end
                end
            end

            -- Remove if item is gone
            if itemData.count <= 0 then table.remove(betterList, i) end
        end

        if #betterList == 0 then -- If betterList is entirely cleared, no need to do anything else
            SetData(diskCache, CACHE_FOLDER..diskId)
            --goto INPUT_DISK_CONTINUE
            return true
        end

        -- Slow method, loops through all partitions and matches with regex
        for partId, partData in pairs (diskData) do
            if DISK_METADATA[partId] then goto INPUT_PART_CONTINUE end

            local rule = partData.rule

            for i=#betterList, 1, -1 do
                local itemData = betterList[i]
                local matched = rule == "*" -- * includes all, no point doing a match check for it
                if not matched then for _,text in ipairs(itemData.strings) do
                    if text:match(rule) then
                        matched = true
                        break
                    end
                end end

                if matched then
                    for _, sourceSlot in ipairs(itemData.slots) do
                        if itemData.count <= 0 then break end

                        for targetSlot = partData.starts, partData.starts+partData.size-1, 1 do
                            local transferred = peripheral.call(INPUT_PERIPHERAL, "pushItems", diskData["periph"], sourceSlot, 9999, targetSlot) or 0
                            if transferred > 0 then -- Only runs if a transfer happened
                                itemData.count = itemData.count - transferred

                                -- Update cache to include targetSlot for this itemId
                                diskCache[itemData.itemId] = diskCache[itemData.itemId] or {}
                                local slotExists = false
                                for _, s in ipairs(diskCache[itemData.itemId]) do
                                    if s == targetSlot then
                                        slotExists = true
                                        break
                                    end
                                end
                                if not slotExists then table.insert(diskCache[itemData.itemId], targetSlot) end
                            end
                        end
                    end
                end

                -- Remove if item is gone
                if itemData.count <= 0 then table.remove(betterList, i) end
            end

            ::INPUT_PART_CONTINUE::
        end

        SetData(diskCache, CACHE_FOLDER..diskId)
        ::INPUT_DISK_CONTINUE::
    end

    if betterList and #betterList > 0 then
        print("TAD Error: Not enough space, try paritioning some more!")
        return false
    else return true end
end

--- Searches through the cached for the provided search term<br>
--- ToTransfer value of >0 will transfer that amount to OUTPUT_PERIPHERAL
---@param search string
---@param optionalToTransfer integer|nil
---@return boolean
function SearchItems(search, optionalToTransfer)
    if not search or search == "" then
        print("TAD Error: Include a search term!")
        return false
    end

    local outPeriph = peripheral.wrap(OUTPUT_PERIPHERAL)
    if not outPeriph or not peripheral.hasType(outPeriph, "inventory") then
        print("TAD Error: Invalid output container!")
        return false
    end

    local data = GetData()
    if not data then
        print("TAD Error: Cannot search without data.json!")
        return false
    end

    if not fs.exists(CACHE_FOLDER) or not fs.isDir(CACHE_FOLDER) then
        print("TAD Error: Invalid or missing cache folder!")
        return false
    end

    --local files = fs.list(CACHE_FOLDER)
    optionalToTransfer = SafeToInt(optionalToTransfer)
    local doTransfer = optionalToTransfer ~= nil and optionalToTransfer > 0
    -- Loops through every file in the cache folder
    for diskId, diskData in pairs(data) do
        local diskCache = GetData(CACHE_FOLDER..diskId)
        if diskCache then
            local diskPeriph = peripheral.wrap(diskData["periph"])
            
            -- Loop through every itemId and their slots
            for itemId, slots in pairs(diskCache) do
                if itemId==search or string.find(itemId, search, 1, true) or itemId:match(search) then
                    if doTransfer then
                        -- Loop through every slot until optionalToTransfer <= 0
                        for i=#slots, 1, -1 do
                            local slot = slots[i]
                            local transferred = peripheral.call(diskData["periph"], "pushItems", OUTPUT_PERIPHERAL, slot, optionalToTransfer)
                            
                            if transferred > 0 then
                                optionalToTransfer = optionalToTransfer - transferred

                                -- Update cache IF slot is empty
                                if diskPeriph then
                                    local detail = diskPeriph.getItemDetail(slot)
                                    if not detail then table.remove(slots, i) end
                                end

                                -- If transferred everything, save cache then exit
                                if optionalToTransfer <= 0 then
                                    SetData(diskCache, CACHE_FOLDER..diskId)
                                    return true
                                end
                            end
                        end

                        -- If all slots for this itemId are empty, remove from cache
                        if #slots == 0 then diskCache[itemId] = nil end
                    else print('Found "'..itemId..'" (x)'..#slots..' slots) in "'..diskId..'"') end
                end
            end
            -- Save diskCache here
            SetData(diskCache, CACHE_FOLDER..diskId)
        end
    end

    return true
end

--- Gets a list of all diskIds
---@return table
function GetDiskIds()
    local data = GetData()
    if not data then return {}
    else return GetKeys(data) end
end

--- Gets a list of all partIds for this disk
---@param diskId string
---@return table
function GetPartIds(diskId)
    local data = GetData()
    if not data then return {}
    else return GetKeys(data[diskId], DISK_METADATA) end
end

--- Returns how many slots a disk has
---@param diskId string
---@return integer
function GetDiskSlotCount(diskId)
    local data = GetData()
    if not data then return -1
    else
        local diskData = data[diskId]
        if not diskData then return -1
        else return diskData["size"] end
    end
end