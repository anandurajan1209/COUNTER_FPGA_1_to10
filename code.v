`timescale 1ns / 1ps

module top #(
    parameter [26:0] TICK_CYCLES = 27'd33_333_333,
    parameter [19:0] DEBOUNCE_CYCLES = 20'd1_000_000
) (
    input wire clk_100mhz,
    input wire GPIO_PB_SW3,         // BTN3 for Reset
    
    // Right 7-Segment Block (Block 0)
    output reg [3:0] GPIO_7SEG_0_AN,
    output reg [7:0] GPIO_7SEG_0_SEG,
    
    // Left 7-Segment Block (Block 1)
    output reg [3:0] GPIO_7SEG_1_AN,
    output reg [7:0] GPIO_7SEG_1_SEG,

    // 4-bit LED output for Left Counter binary representation
    output wire [3:0] GPIO_LED
);
    // -------------------------------------------------------------
    // 1. Reset Button Debouncer (BTN3)
    // -------------------------------------------------------------
    (* ASYNC_REG = "TRUE" *) reg [1:0] button_sync = 0;
    reg [19:0] stable_cycles = 0;
    reg pressed = 0;
    reg rst_pressed = 0;

    always @(posedge clk_100mhz) begin
        button_sync <= {button_sync[0], GPIO_PB_SW3};
        rst_pressed <= 0;
        if (button_sync[1] == pressed) begin
            stable_cycles <= 0;
        end else if (stable_cycles == DEBOUNCE_CYCLES - 1'b1) begin
            stable_cycles <= 0;
            pressed <= button_sync[1];
            rst_pressed <= button_sync[1];
        end else begin
            stable_cycles <= stable_cycles + 1'b1;
        end
    end

    // 2. One clock-enable pulse per interval (about 3 Hz at 100 MHz)
    reg [26:0] tick_counter = 0;
    reg tick_enable = 0;

    always @(posedge clk_100mhz) begin
        if (rst_pressed) begin
            tick_counter <= 0;
            tick_enable <= 0;
        end else if (tick_counter == TICK_CYCLES - 1'b1) begin
            tick_counter <= 0;
            tick_enable <= 1'b1;
        end else begin
            tick_counter <= tick_counter + 1;
            tick_enable <= 1'b0;
        end
    end
    // -------------------------------------------------------------
    // 3. Main Counter State Machine
    // -------------------------------------------------------------
    reg [3:0] right_count = 4'd1;
    reg [3:0] left_count  = 4'd0;
    reg is_finished       = 1'b0;
    // Tie the left count directly to the 4 LEDs
    assign GPIO_LED = left_count;

    always @(posedge clk_100mhz) begin
        if (rst_pressed) begin
            // RESET EVERYTHING
            right_count <= 4'd1;
            left_count  <= 4'd0;
            is_finished <= 1'b0;
        end else if (!is_finished && tick_enable) begin
            if (right_count == 4'd10) begin
                right_count <= 4'd1;           // Reset right counter to 1
                if (left_count == 4'd9) begin
                    left_count  <= 4'd10;      // Left hits 10
                    is_finished <= 1'b1;       // Trigger "FINISHED" state
                end else begin
                    left_count <= left_count + 1;
                end
            end else begin
                right_count <= right_count + 1;
            end
        end
    end
    // -------------------------------------------------------------
    // 4. 7-Segment Decoder ROM (Active Low: 0=ON, 1=OFF)
    // -------------------------------------------------------------
    function [7:0] encode_char(input [4:0] val);
        case(val)
            5'd0:  encode_char = 8'b1100_0000; // '0'
            5'd1:  encode_char = 8'b1111_1001; // '1'
            5'd2:  encode_char = 8'b1010_0100; // '2'
            5'd3:  encode_char = 8'b1011_0000; // '3'
            5'd4:  encode_char = 8'b1001_1001; // '4'
            5'd5:  encode_char = 8'b1001_0010; // '5'
            5'd6:  encode_char = 8'b1000_0010; // '6'
            5'd7:  encode_char = 8'b1111_1000; // '7'
            5'd8:  encode_char = 8'b1000_0000; // '8'
            5'd9:  encode_char = 8'b1001_0000; // '9'
            
            // Letters for "FInISHEd"
            5'd11: encode_char = 8'b1000_1110; // 'F'
            5'd12: encode_char = 8'b1111_1001; // 'I'
            5'd13: encode_char = 8'b1010_1011; // 'n'
            5'd14: encode_char = 8'b1001_0010; // 'S'
            5'd15: encode_char = 8'b1000_1001; // 'H'
            5'd16: encode_char = 8'b1000_0110; // 'E'
            5'd17: encode_char = 8'b1010_0001; // 'd'
            
            default: encode_char = 8'b1111_1111; // Blank
        endcase
    endfunction

    // -------------------------------------------------------------
    // 5. Anode Multiplexer (~3kHz Refresh Rate)
    // -------------------------------------------------------------
    reg [16:0] refresh_counter = 0;
    wire [1:0] active_anode;

    always @(posedge clk_100mhz) begin
        refresh_counter <= refresh_counter + 1;
    end
    assign active_anode = refresh_counter[16:15];

    always @(*) begin
        // Default state: turn everything off (Active Low)
        GPIO_7SEG_0_AN = 4'b1111;
        GPIO_7SEG_1_AN = 4'b1111;
        GPIO_7SEG_0_SEG = 8'hFF;
        GPIO_7SEG_1_SEG = 8'hFF;

        if (is_finished) begin
            // -----------------------------------------------------
            // STATE: "FINISHED"
            // Right Block (Block 0) shows "F I n I"
            // Left Block (Block 1) shows "S H E d"
            // -----------------------------------------------------
            case(active_anode)
                2'b00: begin 
                    GPIO_7SEG_1_AN = 4'b0111; GPIO_7SEG_1_SEG = encode_char(5'd14); // S (Left)
                    GPIO_7SEG_0_AN = 4'b0111; GPIO_7SEG_0_SEG = encode_char(5'd11); // F (Right)
                end
                2'b01: begin 
                    GPIO_7SEG_1_AN = 4'b1011; GPIO_7SEG_1_SEG = encode_char(5'd15); // H (Left)
                    GPIO_7SEG_0_AN = 4'b1011; GPIO_7SEG_0_SEG = encode_char(5'd12); // I (Right)
                end
                2'b10: begin 
                    GPIO_7SEG_1_AN = 4'b1101; GPIO_7SEG_1_SEG = encode_char(5'd16); // E (Left)
                    GPIO_7SEG_0_AN = 4'b1101; GPIO_7SEG_0_SEG = encode_char(5'd13); // n (Right)
                end
                2'b11: begin 
                    GPIO_7SEG_1_AN = 4'b1110; GPIO_7SEG_1_SEG = encode_char(5'd17); // d (Left)
                    GPIO_7SEG_0_AN = 4'b1110; GPIO_7SEG_0_SEG = encode_char(5'd12); // I (Right)
                end
            endcase
            
        end else begin
            // -----------------------------------------------------
            // STATE: Counting Mode
            // -----------------------------------------------------
            
            // --- LEFT BLOCK (Left Counter) ---
            if (left_count > 0) begin
                if (left_count == 4'd10) begin
                    case(active_anode)
                        2'b10: begin GPIO_7SEG_1_AN = 4'b1101; GPIO_7SEG_1_SEG = encode_char(5'd1); end
                        2'b11: begin GPIO_7SEG_1_AN = 4'b1110; GPIO_7SEG_1_SEG = encode_char(5'd0); end
                        default: begin end // Unused digits stay blank
                    endcase
                end else begin
                    if (active_anode == 2'b11) begin
                        GPIO_7SEG_1_AN = 4'b1110;
                        GPIO_7SEG_1_SEG = encode_char({1'b0, left_count});
                    end
                end
            end

            // --- RIGHT BLOCK (Right Counter) ---
            if (right_count == 4'd10) begin
                case(active_anode)
                    2'b10: begin GPIO_7SEG_0_AN = 4'b1101; GPIO_7SEG_0_SEG = encode_char(5'd1); end
                    2'b11: begin GPIO_7SEG_0_AN = 4'b1110; GPIO_7SEG_0_SEG = encode_char(5'd0); end
                    default: begin end // Unused digits stay blank
                endcase
            end else begin
                if (active_anode == 2'b11) begin
                    GPIO_7SEG_0_AN = 4'b1110;
                    GPIO_7SEG_0_SEG = encode_char({1'b0, right_count});
                end
            end
        end
    end

endmodule
