# vivado -mode batch -source kv260_demos_vivado.tcl [-tclargs pkgen|sign|verify|all]
set root [file normalize [file join [file dirname [info script]] ..]]
set choice all
if {$argc > 0} {set choice [lindex $argv 0]}
if {$choice ni {all pkgen sign verify}} {error "Choose all, pkgen, sign or verify"}
create_project -force kv260_axi_demos [file join $root sim build vivado_kv260_axi_demos] -part xck26-sfvc784-2LV-c
set sources [concat [glob $root/rtl/common/*.v] [glob $root/rtl/wots/*.v] \
    [glob $root/rtl/shake/*.v] [glob $root/rtl/third_party/keccak-mlkem/*.v] \
    [list $root/rtl/soc/wots_accel_core.v $root/rtl/soc/wots_frame_rx.v \
          $root/rtl/soc/wots_frame_tx.v $root/rtl/soc/wots_accel_axi.v]]
add_files $sources
set inc [list $root/rtl/include $root/rtl/third_party/keccak-mlkem]
set_property include_dirs $inc [get_filesets sources_1]
add_files -fileset sim_1 [concat [list $root/tb/wots_kv260_demo_case.v] [glob $root/tb/tb_wots_kv260_*.v]]
set_property include_dirs $inc [get_filesets sim_1]
set_property xsim.simulate.runtime all [get_filesets sim_1]
foreach mode {pkgen sign verify} {
    if {$choice ne "all" && $choice ne $mode} {continue}
    set_property top tb_wots_kv260_$mode [get_filesets sim_1]
    launch_simulation -simset sim_1 -mode behavioral
    close_sim
}
