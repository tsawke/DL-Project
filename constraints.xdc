## Clock signal
set_property PACKAGE_PIN W5 [get_ports clk]
set_property IOSTANDARD LVCMOS33 [get_ports clk]
create_clock -add -name sys_clk_pin -period 10.00 -waveform {0 5} [get_ports clk]

## Reset (Active Low) -> Using Center Button (U18) 
## Note: Buttons are usually Active High on Basys3, so this might need logic inversion if 'rst_n' implies Active Low. 
## If the RTL expects rst_n (0=reset), and Button=1 pressed, we might need a wrapper or change constraint. 
## Assuming the design expects 0 for reset. If we map it to a button that is 0 when released, 
## it will be in reset only when pressed if we treat it as active low? 
## Let's check logic: rst_n=0 -> reset. Button released=0. So system is in reset when button is released? 
## That's bad. Usually we want rst_n=1 for normal op. 
## If we map to a switch, we can control it. Let's map to Center Button but we might need to check RTL.
## RTL: "if (!rst_n) ...". So 0 is reset.
## Basys3 Button: 0 released, 1 pressed. 
## If we wire Button DIRECTLY to rst_n: Released(0) -> Reset. Pressed(1) -> Run. 
## This effectively makes it a "Hold to Run" button, or we must use a Switch for Reset.
## Let's use SW[15] (R18) for Reset to be safe and persistent, or specific reset logic.
## Actually, 'btn[1]' is labeled 'btn_reset' in matrix_calc_top.
## Let's Check matrix_calc_top.v. 'input wire rst_n'.
## Let's map 'rst_n' to a Switch (e.g., SW15) or verify if there is board inversion. 
## Convention: Use SW15 as System Reset (Active Low -> Switch DOWN = Reset, Switch UP = Run) seems standard for manual verification.
set_property PACKAGE_PIN R2 [get_ports rst_n]
set_property IOSTANDARD LVCMOS33 [get_ports rst_n]

## UART
set_property PACKAGE_PIN B18 [get_ports uart_rx_in]
set_property IOSTANDARD LVCMOS33 [get_ports uart_rx_in]
set_property PACKAGE_PIN A18 [get_ports uart_tx_out]
set_property IOSTANDARD LVCMOS33 [get_ports uart_tx_out]

## Switches
set_property PACKAGE_PIN V17 [get_ports {sw[0]}]
set_property IOSTANDARD LVCMOS33 [get_ports {sw[0]}]
set_property PACKAGE_PIN V16 [get_ports {sw[1]}]
set_property IOSTANDARD LVCMOS33 [get_ports {sw[1]}]
set_property PACKAGE_PIN W16 [get_ports {sw[2]}]
set_property IOSTANDARD LVCMOS33 [get_ports {sw[2]}]
set_property PACKAGE_PIN W17 [get_ports {sw[3]}]
set_property IOSTANDARD LVCMOS33 [get_ports {sw[3]}]
set_property PACKAGE_PIN W15 [get_ports {sw[4]}]
set_property IOSTANDARD LVCMOS33 [get_ports {sw[4]}]
set_property PACKAGE_PIN V15 [get_ports {sw[5]}]
set_property IOSTANDARD LVCMOS33 [get_ports {sw[5]}]
set_property PACKAGE_PIN W14 [get_ports {sw[6]}]
set_property IOSTANDARD LVCMOS33 [get_ports {sw[6]}]
set_property PACKAGE_PIN W13 [get_ports {sw[7]}]
set_property IOSTANDARD LVCMOS33 [get_ports {sw[7]}]

## Buttons
## btn[0]: Confirm (Center? Let's use Center U18)
## btn[1]: Reset Logic (Top? T18) -> Wait, rst_n is global reset. btn[1] is 'btn_reset' (Logic Reset?).
## Inputs are: btn[4:0].
## let's map: 0:C, 1:U, 2:L, 3:R, 4:D
set_property PACKAGE_PIN U18 [get_ports {btn[0]}]
set_property IOSTANDARD LVCMOS33 [get_ports {btn[0]}]
set_property PACKAGE_PIN T18 [get_ports {btn[1]}]
set_property IOSTANDARD LVCMOS33 [get_ports {btn[1]}]
set_property PACKAGE_PIN W19 [get_ports {btn[2]}]
set_property IOSTANDARD LVCMOS33 [get_ports {btn[2]}]
set_property PACKAGE_PIN T17 [get_ports {btn[3]}]
set_property IOSTANDARD LVCMOS33 [get_ports {btn[3]}]
set_property PACKAGE_PIN U17 [get_ports {btn[4]}]
set_property IOSTANDARD LVCMOS33 [get_ports {btn[4]}]

## LEDs
set_property PACKAGE_PIN U16 [get_ports {led[0]}]
set_property IOSTANDARD LVCMOS33 [get_ports {led[0]}]
set_property PACKAGE_PIN E19 [get_ports {led[1]}]
set_property IOSTANDARD LVCMOS33 [get_ports {led[1]}]
set_property PACKAGE_PIN U19 [get_ports {led[2]}]
set_property IOSTANDARD LVCMOS33 [get_ports {led[2]}]
set_property PACKAGE_PIN V19 [get_ports {led[3]}]
set_property IOSTANDARD LVCMOS33 [get_ports {led[3]}]
set_property PACKAGE_PIN W18 [get_ports {led[4]}]
set_property IOSTANDARD LVCMOS33 [get_ports {led[4]}]
set_property PACKAGE_PIN U15 [get_ports {led[5]}]
set_property IOSTANDARD LVCMOS33 [get_ports {led[5]}]
set_property PACKAGE_PIN U14 [get_ports {led[6]}]
set_property IOSTANDARD LVCMOS33 [get_ports {led[6]}]
set_property PACKAGE_PIN V14 [get_ports {led[7]}]
set_property IOSTANDARD LVCMOS33 [get_ports {led[7]}]

## 7-Segment Display
## Cathodes (seg_seg)
set_property PACKAGE_PIN W7 [get_ports {seg_seg[0]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_seg[0]}]
set_property PACKAGE_PIN W6 [get_ports {seg_seg[1]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_seg[1]}]
set_property PACKAGE_PIN U8 [get_ports {seg_seg[2]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_seg[2]}]
set_property PACKAGE_PIN V8 [get_ports {seg_seg[3]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_seg[3]}]
set_property PACKAGE_PIN U5 [get_ports {seg_seg[4]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_seg[4]}]
set_property PACKAGE_PIN V5 [get_ports {seg_seg[5]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_seg[5]}]
set_property PACKAGE_PIN U7 [get_ports {seg_seg[6]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_seg[6]}]
set_property PACKAGE_PIN V7 [get_ports {seg_seg[7]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_seg[7]}]

## Anodes (seg_an)
set_property PACKAGE_PIN U2 [get_ports {seg_an[0]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_an[0]}]
set_property PACKAGE_PIN U4 [get_ports {seg_an[1]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_an[1]}]
set_property PACKAGE_PIN V4 [get_ports {seg_an[2]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_an[2]}]
set_property PACKAGE_PIN W4 [get_ports {seg_an[3]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg_an[3]}]

