# vivado -mode batch -source de2_demos_vivado.tcl [-tclargs pkgen|sign|verify|all]
set root [file normalize [file join [file dirname [info script]] ..]]
set choice all
if {$argc > 0} {set choice [lindex $argv 0]}
if {$choice ni {all pkgen sign verify}} {error "Choose all, pkgen, sign or verify"}
create_project -force de2_demos [file join $root sim build vivado_de2_demos] -part xc7z020clg400-1
# Part is for simulator setup only; the DUT remains Intel Avalon RTL.
set sources [concat [glob $root/rtl/common/*.v] [glob $root/rtl/wots/*.v] \
    [glob $root/rtl/shake/*.v] [glob $root/rtl/third_party/keccak-mlkem/*.v] \
    [list $root/rtl/soc/wots_accel_core.v $root/rtl/soc/wots_frame_rx.v \
          $root/rtl/soc/wots_frame_tx.v $root/rtl/soc/wots_accel_avalon.v]]
add_files $sources
set inc [list $root/rtl/include $root/rtl/third_party/keccak-mlkem]
set_property include_dirs $inc [get_filesets sources_1]
add_files -fileset sim_1 [concat [list $root/tb/wots_de2_demo_case.v] [glob $root/tb/tb_wots_de2_*.v]]
set_property include_dirs $inc [get_filesets sim_1]
set_property xsim.simulate.runtime all [get_filesets sim_1]
foreach mode {pkgen sign verify} {
    if {$choice ne "all" && $choice ne $mode} {continue}
    set_property top tb_wots_de2_$mode [get_filesets sim_1]
    launch_simulation -simset sim_1 -mode behavioral
    close_sim
}
