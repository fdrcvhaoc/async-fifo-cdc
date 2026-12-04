## Primary Clock Definitions (100 MHz Write Clock, ~76.9 MHz Read Clock)
create_clock -period 10.000 -name wclk [get_ports wclk]
create_clock -period 13.000 -name rclk [get_ports rclk]

## Declare Clock Domains Asynchronous
set_clock_groups -asynchronous -group [get_clocks wclk] -group [get_clocks rclk]

## Bound Max Skew on Gray-Code CDC Paths to 1 Destination Clock Period
set_max_delay -datapath_only -from [get_cells -hier -filter {NAME =~ *rptr_reg*}] -to [get_cells -hier -filter {NAME =~ *sync_r2w/sync_reg1_reg*}] 10.000
set_max_delay -datapath_only -from [get_cells -hier -filter {NAME =~ *wptr_reg*}] -to [get_cells -hier -filter {NAME =~ *sync_w2r/sync_reg1_reg*}] 13.000