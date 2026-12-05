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
            if k ~= "size" and k ~= "stack_size" then
                table.insert(partition_keys, k)
            end
        end
        
        -- Format the main disk header line
        local slot_word = (slot_size == 1) and "slot" or "slots"
        local disk_header = string.format("%s - %d %s - %d items", diskId, slot_size, slot_word, total_items)
        
        -- If no partitions, just print the disk header
        if #partition_keys == 0 then print(disk_header)
        else
            -- Print the disk header first
            print(disk_header)
            
            -- Loops through every partition in this disk
            for i, part_name in ipairs(partition_keys) do
                local part_info = disk_content[part_name]
                
                -- Branch formatting for tree view
                local branch_char = (i == #partition_keys) and "└─" or "├─"
                
                print(branch_char .. part_name .. " - " .. part_info.size .. " slots - " .. part_info.rule)
            end
        end
    end
end