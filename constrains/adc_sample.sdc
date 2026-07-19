# DR1_PHY_OSCDIV is an internal clock source. TD does not automatically create
# a timing clock on its divided output. DIV=128 gives about 2.08 MHz nominally.
# The oscillator tolerance is about +/-40%, so use a conservative 340 ns
# period (about 2.94 MHz) for timing analysis of the surrounding control logic.
# TD 6.2 may still report USR-6113 for clocks generated inside DR1_PHY_ADC;
# that is an internal hard-macro timing-model warning, not a disconnected
# adc_pl_clk signal, provided this constraint is loaded and the IP uses PL clk.
create_clock -name adc_pl_clk -period 340.000 -waveform {0.000 170.000} [get_pins {u_adc_oscdiv.osc_clk}]
