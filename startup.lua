-- This is the autocomplete for TreatAsDisk
dofile("tad/api.lua")

local completion = require("cc.completion")

local function completeTad(_, index, text, previousText)
    if index == 1 then
        return completion.choice(text, {
            "reload", "recache", "list", "part", "meta",
            "rule", "input", "search", "output", "help"
        })
    end

    local subcmd = previousText[2]

    if index == 2 then
        -- tad list + tad meta(data)
        if subcmd == "list" or subcmd == "l" or subcmd == "meta" or subcmd == "m" then
            if type(GetDiskIds) == "function" then
                return completion.choice(text, GetDiskIds())
            end
        elseif subcmd == "part" or subcmd == "p" then -- tad part
            return completion.choice(text, {"add", "remove", "resize",})
        elseif subcmd == "rule" or subcmd == "r" then -- tad rule
            return completion.choice(text, {"set", "clear"})
        end
    end

    if subcmd == "part" or subcmd == "p" then
        local action = previousText[3]
        -- All part commands have the DISK_ID arg
        if index == 3 then return completion.choice(text, GetDiskIds())
        elseif index == 4 and action ~= "add" then
            -- PART_LABEL arg for remove/resize
            local diskId = previousText[4]
            if diskId then return completion.choice(text, GetPartIds(diskId)) end
        elseif index == 5 and (action == "add" or action == "resize") then
            -- SIZE arg for "tad part add DISK_ID PART_LABEL SIZE"
            local diskId = previousText[4]
            if diskId then
                local slotCount = GetDiskSlotCount(diskId)
                if slotCount and slotCount > 0 then
                    local sizes = {}
                    for i=slotCount, 1, -1 do table.insert(sizes, tostring(i)) end
                    return completion.choice(text, sizes)
                end
            end
        end
    elseif subcmd == "rule" or subcmd == "r" then
        if index == 3 then return completion.choice(text, GetDiskIds()) -- DISK_ID arg
        elseif index == 4 then
            -- PART_LABEL arg
            local diskId = previousText[4]
            return completion.choice(text, GetPartIds(diskId))
        end
    end

    return nil
end

-- Register the completion function for tad.lua
shell.setCompletionFunction("tad.lua", completeTad)

-- Deletes the custom MOTD for first installation
local motdPath = "tad/motd"
if fs.exists(motdPath) then fs.delete(motdPath) end
if settings.get("motd.path")==motdPath then settings.unset("motd.path") end