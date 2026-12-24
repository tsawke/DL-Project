## Ego1 Board Constraints File (XC7A35T-1CSG324C)
## Based on Ego1 User Manual v2.2

## =============================================================================
## Clock Signal (100MHz - EGO1 Board Standard)
## =============================================================================
set_property PACKAGE_PIN P17 [get_ports clk]
set_property IOSTANDARD LVCMOS33 [get_ports clk]
create_clock -add -name sys_clk_pin -period 10.00 -waveform {0 5} [get_ports clk]

## =============================================================================
## Reset Button (Active High when pressed - directly use as rst_n inverted)
## =============================================================================
set_property PACKAGE_PIN P15 [get_ports rst_n]
set_property IOSTANDARD LVCMOS33 [get_ports rst_n]

## =============================================================================
## General Buttons (Active High when pressed)
## S0=Confirm, S1=Reset, S2-S4=Reserved
## =============================================================================
set_property PACKAGE_PIN R11 [get_ports {btn[0]}]
set_property IOSTANDARD LVCMOS33 [get_ports {btn[0]}]
set_property PACKAGE_PIN R17 [get_ports {btn[1]}]
set_property IOSTANDARD LVCMOS33 [get_ports {btn[1]}]
set_property PACKAGE_PIN R15 [get_ports {btn[2]}]
set_property IOSTANDARD LVCMOS33 [get_ports {btn[2]}]
set_property PACKAGE_PIN V1 [get_ports {btn[3]}]
set_property IOSTANDARD LVCMOS33 [get_ports {btn[3]}]
set_property PACKAGE_PIN U4 [get_ports {btn[4]}]
set_property IOSTANDARD LVCMOS33 [get_ports {btn[4]}]

## =============================================================================
## Slide Switches (SW0-SW7)
## =============================================================================
set_property PACKAGE_PIN R1 [get_ports {sw[0]}]
set_property IOSTANDARD LVCMOS33 [get_ports {sw[0]}]
set_property PACKAGE_PIN N4 [get_ports {sw[1]}]
set_property IOSTANDARD LVCMOS33 [get_ports {sw[1]}]
set_property PACKAGE_PIN M4 [get_ports {sw[2]}]
set_property IOSTANDARD LVCMOS33 [get_ports {sw[2]}]
set_property PACKAGE_PIN R2 [get_ports {sw[3]}]
set_property IOSTANDARD LVCMOS33 [get_ports {sw[3]}]
set_property PACKAGE_PIN P2 [get_ports {sw[4]}]
set_property IOSTANDARD LVCMOS33 [get_ports {sw[4]}]
set_property PACKAGE_PIN P3 [get_ports {sw[5]}]
set_property IOSTANDARD LVCMOS33 [get_ports {sw[5]}]
set_property PACKAGE_PIN P4 [get_ports {sw[6]}]
set_property IOSTANDARD LVCMOS33 [get_ports {sw[6]}]
set_property PACKAGE_PIN P5 [get_ports {sw[7]}]
set_property IOSTANDARD LVCMOS33 [get_ports {sw[7]}]

## =============================================================================
## LEDs (Active High) - Using first 8 LEDs (D1_0 to D1_7)
## =============================================================================
set_property PACKAGE_PIN K3 [get_ports {led[0]}]
set_property IOSTANDARD LVCMOS33 [get_ports {led[0]}]
set_property PACKAGE_PIN M1 [get_ports {led[1]}]
set_property IOSTANDARD LVCMOS33 [get_ports {led[1]}]
set_property PACKAGE_PIN L1 [get_ports {led[2]}]
set_property IOSTANDARD LVCMOS33 [get_ports {led[2]}]
set_property PACKAGE_PIN K6 [get_ports {led[3]}]
set_property IOSTANDARD LVCMOS33 [get_ports {led[3]}]
set_property PACKAGE_PIN J5 [get_ports {led[4]}]
set_property IOSTANDARD LVCMOS33 [get_ports {led[4]}]
set_property PACKAGE_PIN H5 [get_ports {led[5]}]
set_property IOSTANDARD LVCMOS33 [get_ports {led[5]}]
set_property PACKAGE_PIN H6 [get_ports {led[6]}]
set_property IOSTANDARD LVCMOS33 [get_ports {led[6]}]
set_property PACKAGE_PIN K1 [get_ports {led[7]}]
set_property IOSTANDARD LVCMOS33 [get_ports {led[7]}]

## =============================================================================
## Seven-Segment Display - First Display (Common Cathode = Active High)
## Segments: A0-G0, DP0 -> seg_seg[7:0]
## =============================================================================
set_property PACKAGE_PIN B4 [get_ports {seg_seg[0]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_seg[0]}]
set_property PACKAGE_PIN A4 [get_ports {seg_seg[1]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_seg[1]}]
set_property PACKAGE_PIN A3 [get_ports {seg_seg[2]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_seg[2]}]
set_property PACKAGE_PIN B1 [get_ports {seg_seg[3]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_seg[3]}]
set_property PACKAGE_PIN A1 [get_ports {seg_seg[4]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_seg[4]}]
set_property PACKAGE_PIN B3 [get_ports {seg_seg[5]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_seg[5]}]
set_property PACKAGE_PIN B2 [get_ports {seg_seg[6]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_seg[6]}]
set_property PACKAGE_PIN D5 [get_ports {seg_seg[7]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_seg[7]}]

## =============================================================================
## Seven-Segment Display - Second Display (Common Cathode = Active High)
## Segments: A1-G1, DP1 -> seg_seg2[7:0] (for digits 4-7)
## =============================================================================
set_property PACKAGE_PIN D4 [get_ports {seg_seg2[0]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_seg2[0]}]
set_property PACKAGE_PIN E3 [get_ports {seg_seg2[1]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_seg2[1]}]
set_property PACKAGE_PIN D3 [get_ports {seg_seg2[2]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_seg2[2]}]
set_property PACKAGE_PIN F4 [get_ports {seg_seg2[3]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_seg2[3]}]
set_property PACKAGE_PIN F3 [get_ports {seg_seg2[4]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_seg2[4]}]
set_property PACKAGE_PIN E2 [get_ports {seg_seg2[5]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_seg2[5]}]
set_property PACKAGE_PIN D2 [get_ports {seg_seg2[6]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_seg2[6]}]
set_property PACKAGE_PIN H2 [get_ports {seg_seg2[7]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_seg2[7]}]

## =============================================================================
## Seven-Segment Display - Digit Select (Active High for Common Cathode)
## BIT1-BIT4 = First display, BIT5-BIT8 = Second display
## =============================================================================
set_property PACKAGE_PIN G2 [get_ports {seg_an[0]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_an[0]}]
set_property PACKAGE_PIN C2 [get_ports {seg_an[1]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_an[1]}]
set_property PACKAGE_PIN C1 [get_ports {seg_an[2]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_an[2]}]
set_property PACKAGE_PIN H1 [get_ports {seg_an[3]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_an[3]}]
set_property PACKAGE_PIN G1 [get_ports {seg_an[4]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_an[4]}]
set_property PACKAGE_PIN F1 [get_ports {seg_an[5]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_an[5]}]
set_property PACKAGE_PIN E1 [get_ports {seg_an[6]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_an[6]}]
set_property PACKAGE_PIN G6 [get_ports {seg_an[7]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_an[7]}]

## =============================================================================
## UART Interface
## Note: Manual labels are from external device perspective
## UART_TX (N5) = FPGA receives, UART_RX (T4) = FPGA sends
## =============================================================================
set_property PACKAGE_PIN N5 [get_ports uart_rx_in]
set_property IOSTANDARD LVCMOS33 [get_ports uart_rx_in]
set_property PACKAGE_PIN T4 [get_ports uart_tx_out]
set_property IOSTANDARD LVCMOS33 [get_ports uart_tx_out]

## =============================================================================
## Configuration
## =============================================================================
set_property CFGBVS VCCO [current_design]
set_property CONFIG_VOLTAGE 3.3 [current_design]
