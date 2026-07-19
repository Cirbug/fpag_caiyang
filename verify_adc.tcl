set project_name adc_sample_verify
set project_file [file normalize "./${project_name}.al"]

if {[file exists $project_file]} {
    open_project $project_file
} else {
    create_project $project_name ./ -family dr1 -device DR1M90GEG400 -speed 2
    add_files ./hdl/adc_sample_top.v
    add_files ./al_ip/ADC_CORE/ADC_CORE.xml
    add_files ./constrains/adc_sample.adc
    add_files ./constrains/adc_sample.sdc
    top_module adc_sample_top
}

# Add the timing constraint when opening an older verification project that
# was created before adc_sample.sdc existed. TD ignores an already-added file.
add_files ./constrains/adc_sample.sdc

reset_runs syn_1
launch_runs {syn_1 phy_1}
wait_run syn_1
wait_run phy_1
close_project
