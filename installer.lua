local completion = require "cc.completion"
local prefix = "https://raw.githubusercontent.com/DeactivatedMan/treat-as-disk/refs/heads/main/"
local commonFile = "tad/common.lua"

local files = {
    "installer.lua",
    "startup.lua",
    "tad.lua",
    "tad/api.lua",
    "tad/common.lua",
    "tad/disk_mgmt.lua",
    "reconfig_tad.lua"
}
local rejectPeriphs = {
    ["left"]=true, ["right"]=true,
    ["up"]=true, ["down"]=true,
    ["front"]=true,["back"]=true
}

shell.execute("clear")

--region Helpers

-- Returns true if regex doesn't match<br>
-- If no regex, returns the input
local function confirmChoice(prompt, choices, regex, failMsg)
    if prompt and prompt~="" then print(prompt.."\n") end

    local input = read(nil, choices, function(str)
        return completion.choice(str, choices)
    end)

    if not regex then return input
    elseif not input or not input:match(regex) then
        print("\n"..failMsg)
        return true
    end

    return false
end
-- Returns true if table contains value
local function contains(tbl, val)
    for _,name in ipairs(tbl) do
        if name == val then return true end
    end return false
end

-- Removes some values from the table
local function getPeriphs()
    local periphs = peripheral.getNames()
    local newTbl = {}
    for _,item in ipairs(periphs) do
        if not rejectPeriphs[item] and peripheral.hasType(item, "inventory") then table.insert(newTbl, item) end
    end
    return newTbl
end

-- Prompts the user to select a container, used for selecting both input and output container
local function selectContainer(role)
    local lastError = nil
    while true do
        -- Keeps the terminal cleaner by clearning the screen
        shell.execute("clear")
        print(string.format([[
        
Extra setup required, follow below instructions:

Select the %s container
Suggestion: Disconnect all containers except %s]], role, role))
        if lastError then print(lastError.."\n")
        else print("\n\n") end -- Keeps it on the same line, loons cleaner
        local selected = confirmChoice(
            nil,
            getPeriphs()
        )
        if selected and selected ~= "" and contains(peripheral.getNames(), selected) then
            if rejectPeriphs[selected] then lastError = "Container must be connected via modem\nCannot use one container for both input and output"
            elseif not peripheral.hasType(selected, "inventory") then
                lastError = 'Selected peripheral "'..selected..'" is not an inventory container!\n'
            else
                print('Container "'..selected..'" selected as '..role)
                rejectPeriphs[selected] = true
                return selected
            end
        else lastError = 'Container "'..selected..'" not found!\n' end
    end
end
--endregion Helpers

-- Check if any TAD files already exist, then prompt user
local foundFiles = 0
for _,file in ipairs(files) do foundFiles = foundFiles + (fs.exists(file) and 1 or 0) end
if foundFiles > 0 then
    local selected = confirmChoice(
        "\nTAD files ("..foundFiles..") detected, what would you like to do?",
        {"reconfigure", "reinstall", "uninstall"}
    )

    if selected == "reconfigure" then goto RECONFIGURE end
    local quitAfterUninstall = selected == "uninstall"

    -- Uninstall existing TAD files
    print("\nUninstalling current TAD files...")
    for _,file in ipairs(files) do if fs.exists(file) then fs.delete(file) end end
    if quitAfterUninstall then return end

    sleep(0.5)
    shell.execute("clear")
end

-- Prompt for starting the installer
if not confirmChoice(
    "\nInstall TAD ("..#files.." files)? Y or N",
    {"yes", "no"},
    "/Y/i",
    "Quitting installer"
) then return end

-- Installs all the files from github repo
print("\nStarting installation.")
for _,file in ipairs(files) do if file ~= "reconfig_tad.lua" then shell.execute("wget", prefix..file, (file=="installer.lua" and "reconfig_tad.lua" or file) ) end end
if true then -- Goto made me do it, again...
    local motd = fs.open("tad/motd", "w")
    motd.writeLine('TreatAsDisk installed! Try out the "tad" commands!')
    motd.close()
    settings.set("motd.path", "/tad/motd")
    settings.save()
end

shell.execute("clear")
print("\nFiles installed!")
sleep(0.5)

--region Configuration
::RECONFIGURE::
local inputContainer = selectContainer("input")
sleep(0.5)
local outputContainer = selectContainer("output")
sleep(0.5)
shell.execute("clear")
print("\nWriting configuration to file...")

if not fs.exists(commonFile) then
    print('File "common.lua" not found, could not complete setup!')
    return
end

local file = io.open(commonFile, "r")
if not file then print("Could not read common, cannot write configuration!")
else
    local content = file:read("*a")
    file:close()

    -- Replaces the INPUT_PERIPHERAL value
    content = content:gsub(
        'INPUT_PERIPHERAL%s*=%s*"[^"]*"',
        string.format('INPUT_PERIPHERAL = "%s"', inputContainer)
    )
    -- Replaces the OUTPUT_PERIPHERAL value
    content = content:gsub(
        'OUTPUT_PERIPHERAL%s*=%s*"[^"]*"',
        string.format('OUTPUT_PERIPHERAL = "%s"', outputContainer)
    )

    file = io.open(commonFile, "w")
    if not file then print("Could not write to common, cannot write configuration!")
    else
        file:write(content)
        file:close()

        shell.execute("clear")
    end
end
-- Prompt to restart
if confirmChoice(
    "\nSetup complete!\n\nRestart computer? Y or N",
    {"yes", "no"},
    "/Y/i",
    "Restarting computer..."
) then
    sleep(0.5)
    shell.execute("reboot")
end

--endregion Configuration