module mobile_dvfs_controller (
    input  wire clk,         
    input  wire rst,         
    input  wire [7:0] temp_c, // Defines an 8-bit wide vector indexed from bit 7 down to bit 0 with 7 as MSB and 0 as LSB. Takes input from an on-chip temperature sensor via ADC.   
    output reg throttled_clk, 
    output reg [1:0] vdd_level, //Defines a 2-bit digital control bus sent to the phone's Power Management IC (PMIC) telling the buck converter what voltage to output.   
    output reg thermal_warn  
);

    localparam NORMAL = 2'b00,
               WARM   = 2'b01,
               HOT    = 2'b10;

    reg [1:0] state;
    reg [2:0] clk_cnt;

  // 1. Block One [Deciding Thermal Zone]
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state <= NORMAL;
        end 
        else begin
            case (state)
                NORMAL:if (temp_c >= 8'd65) state <= WARM;
                WARM:if (temp_c >= 8'd85) state <= HOT;
                     else if (temp_c <= 8'd60) state <= NORMAL;
                HOT:if (temp_c <= 8'd80) state <= WARM;
                default: state <= NORMAL; //A safety net—if electrical noise ever puts state into an invalid number, reset it safely to NORMAL
            endcase
        end
    end

  // 2. Block Two [Slowing the Clock & Dropping Voltage]
    always @(posedge clk or posedge rst) begin
      if (rst) begin //Sets the 3-bit counter clk_cnt to 000, sets throttled_clk to 0, tells the power supply vdd_level to output maximum voltage (11 = 1.1V), and keeps the warning light thermal_warn off (0)
            clk_cnt       <= 3'd0;
            throttled_clk <= 1'b0;
            vdd_level     <= 2'b11;
            thermal_warn  <= 1'b0;
        end else begin
            clk_cnt <= clk_cnt + 1'b1;
            case (state)
                NORMAL: begin
                    throttled_clk <= ~throttled_clk; //Every clock tick, throttled_clk flips from 0 to 1 or 1 to 0, giving your fastest clock speed.
                    vdd_level     <= 2'b11;          //Supply Nominal 1.1V
                    thermal_warn  <= 1'b0;
                end
                WARM: begin
                    throttled_clk <= clk_cnt[1];     //Connects the output clock to the middle counter bit, cutting the frequency in half so the CPU runs cooler.
                    vdd_level     <= 2'b10;          // Reduced 0.9V
                    thermal_warn  <= 1'b0;
                end
                HOT: begin
                    throttled_clk <= clk_cnt[2];     //Connects the output clock to the slowest counter bit or the MSB, cutting speed to a quarter.
                    vdd_level     <= 2'b01;          //Safe 0.7V
                    thermal_warn  <= 1'b1;           //Alert the OS to dim screen/pause background apps
                end
            endcase
        end
    end
endmodule
