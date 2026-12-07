# Treat As Disk
Treats all containers as disks, with their own partitions to store different sets of items.

Each disk can have an (almost) infinite number of partitions, and each partition has it's own rule using Regex.

Install command: ```wget run https://raw.githubusercontent.com/DeactivatedMan/treat-as-disk/refs/heads/main/installer.lua```

## Commands
`tad reload` - Goes through all connected peripherals and adds any new containers to data.json    
`tad recache` - Goes through all disks in data.json and rewrites their cache

`tad list` - Lists all disks and partitions in a format similar to LSBLK    
`tad list DISK_ID` - Lists all partitions for this disk

`tad part add DISK_ID PART_LABEL SIZE` - Adds a partition under the provided label and size onto the disk    
`tad part remove DISK_ID PART_LABEL` - Removes the partition from the disk    
`tad part resize DISK_ID PART_LABEL NEW_SIZE` - Resizes the partition to the new size if enough space is available

`tad rule set DISK_ID PART_LABEL REGEX` - Sets the rule of the partition to the provided regex    
`tad rule clear DISK_ID PART_LABEL` - Resets the patition's rule to *

`tad input` - Takes all items from the input container and puts it in storage    
`tad search STRING` - Logs all locations matching the inputted string    
`tad output STRING COUNT` - Outputs the set amount of items to the output container

## TUI is in the works