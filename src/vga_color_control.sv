/*

ib_colors we select the Ib_colors in 448<= drawY <= 640, drawX in [608, 640]
cm_colors we select 


*/


module vga_color_control(
        input   logic   Clk, reset,
        input   logic [9:0]     drawX, drawY,
        input   logic [11:0]    cm_colors, ib_colors,   // add more as needed
        output  logic [11:0]    vga_colors
    );
    
    logic [11:0] output_colors;
    
    localparam ib_lb_x = 608;
    localparam ib_ub_x = 639;
    localparam ib_lb_y = 448;
    localparam ib_ub_y = 479;
    
    always_comb begin
        if (ib_lb_x <= drawX && drawX <= ib_ub_x && ib_lb_y <= drawY && drawY <= ib_ub_y) begin
            output_colors = ib_colors;
        end
        else begin
            output_colors = cm_colors;
        end
    end
    
    always_ff @(posedge Clk) begin
        if (reset) begin
            vga_colors <= '0;
        end
        else begin
            vga_colors <= output_colors;
        end
    
    end
    
    
endmodule
