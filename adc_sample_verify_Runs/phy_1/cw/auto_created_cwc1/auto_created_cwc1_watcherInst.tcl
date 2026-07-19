source "F:/AnlogicFpga/TD_Release_2026.1_6.2.190.657/cw/atpl/templa.tcl"
set fd [open "F:/AnlogicFpga/TD_Release_2026.1_6.2.190.657/cw/atpl/cwc.atpl" r]
set tmpl [read $fd]
close $fd
set parser [::tmpl_parser::tmpl_parser $tmpl]

set ComponentName        auto_created_cwc1
set bus_num              2
set cwc_ctrl_len         64
set cwc_bus_ctrl_len     44
set bus_din_num          13
set ram_len              13
set input_pipe_num       0
set output_pipe_num      0
set depth                1024
set capture_ctrl_exist   0
set bus_width            { 12,1 };
set bus_din_pos          { 0,12 };
set bus_ctrl_pos         { 0,40 };
set fp [open "cw/auto_created_cwc1/auto_created_cwc1_watcherInst.sv" w+]
puts $fp [eval $parser]
close $fp
