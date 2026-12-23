`include "automatic-dvfs/design.sv"

module tb_mobile_dvfs;
    reg  clk;
    reg  rst;
    reg  [7:0] temp_c;
    wire throttled_clk;
    wire [1:0] vdd_level;
    wire thermal_warn;

    mobile_dvfs_controller uut (
        .clk(clk), .rst(rst), .temp_c(temp_c),
        .throttled_clk(throttled_clk), .vdd_level(vdd_level), .thermal_warn(thermal_warn)
    ); // Places one copy of your design module onto the virtual breadboard and names it uut (Unit Under Test).
  //.xyz(xyz) connects the chip's pin named .xyz to the testbench's signal (xyz)

    always #5 clk = ~clk; 
  // wait 5 nanoseconds (5 ns) of simulation time
  // Every 5 ns, flip clk from "0 to 1" or "1 to 0"
  // 5 ns HIGH + 5 ns LOW = 10 ns total period, which equals a 100 MHz clock frequency (f = 1/{10ns} = 100MHz)

    initial begin // Unlike always (which loops forever), an initial block runs once from top to bottom starting at time t = 0 ns
        $dumpfile("dump.vcd");
        $dumpvars(0, tb_mobile_dvfs);

        clk = 0; rst = 1; temp_c = 8'd35;//power turns on at room temperature (35°C) with the reset button held down (1).
        #20 rst = 0;//After 20 ns, release the reset button (0), chip starts running normally.

        // simulating heavy gaming heat-up
        #40 temp_c = 8'd66; // Crosses 65°C -> Enters WARM (clock slows, vdd_level drops to 2 i.e. 2'b10)
        #80 temp_c = 8'd86; // Crosses 85°C -> Enters HOT (clock slows further, thermal_warn = 1)
        
        // simulating cooling down (testing hysteresis)
        #80 temp_c = 8'd82; // Still stays HOT because threshold to exit is 80°C!, i.e if a thermal throttle turns ON at 85°C, a 5 °C hysteresis means it stays ON until the temperature cools down to 80°C before turning back OFF.
        #60 temp_c = 8'd78; // Drops below 80°C -> Returns to WARM
        #80 temp_c = 8'd58; // Drops below 60°C -> Returns to NORMAL
        #60 $finish;
    end
endmodule
