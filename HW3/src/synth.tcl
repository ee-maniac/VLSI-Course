set search_path {path}
set target_library {path}
set link_library   {path}
set symbol_library {path}

file mkdir reports

# 1. Original Filter (No Retiming)
analyze -format verilog "../Sources/original_filter.v"
elaborate original_filter -architecture verilog
create_clock clk -period 0.7
set_input_delay -clock clk 0 [all_inputs]
set_output_delay -clock clk 0 [all_outputs]
compile_ultra
check_design
report_qor -significant_digits 4 > "reports/1_orig_qor.rpt"
report_power -significant_digits 4 > "reports/1_orig_power.rpt"
report_area > "reports/1_orig_area.rpt"
report_timing -significant_digits 4 > "reports/1_orig_timing.rpt"

# 2. Original Filter (With -retime)
remove_design -all
analyze -format verilog "../Sources/original_filter.v"
elaborate original_filter -architecture verilog
create_clock clk -period 0.7
set_input_delay -clock clk 0 [all_inputs]
set_output_delay -clock clk 0 [all_outputs]
compile_ultra -retime
check_design
report_qor -significant_digits 4 > "reports/2_retime_qor.rpt"
report_power -significant_digits 4 > "reports/2_retime_power.rpt"
report_area > "reports/2_retime_area.rpt"
report_timing -significant_digits 4 > "reports/2_retime_timing.rpt"

# 3. Manually Optimized Filter (No Retiming)
remove_design -all
analyze -format verilog "../Sources/optimized_filter.v"
elaborate optimized_filter -architecture verilog
create_clock clk -period 0.7
set_input_delay -clock clk 0 [all_inputs]
set_output_delay -clock clk 0 [all_outputs]
compile_ultra
check_design
report_qor -significant_digits 4 > "reports/3_opt_qor.rpt"
report_power -significant_digits 4 > "reports/3_opt_power.rpt"
report_area > "reports/3_opt_area.rpt"
report_timing -significant_digits 4 > "reports/3_opt_timing.rpt"

exit
