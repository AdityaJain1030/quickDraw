/*
Input buffer (32x32) image into the Convolution thing


// can assume that 192 <= mouseX < 448
                   112 <= mouseY < 368
                   so 256 x 256
                   
                   
                   access teh regsiters as drawY, drawX, sicne for VGA drawY goes from top to bottom and so are our "rows"
*/

module input_buffer(
    input   logic           Clk, reset, 
    input   logic           left_click,
    input   logic [15:0]    mouseX, mouseY,
    input   logic [9:0]     drawX, drawY,
    output   logic [3:0]    ib_r, ib_g, ib_b,
    output  logic [31:0] img_buffer [31:0]
    );
    
    // calculating the actual address. We diviide by 8
    localparam OFFSET_X = 192;
    localparam OFFSET_Y = 112;
    logic [4:0] address_x;
    logic [4:0] address_y;
    assign address_x = (mouseX - OFFSET_X) >> 3;
    assign address_y = (mouseY - OFFSET_Y) >> 3;
    
    
    localparam  OFFSET_drawX = 608;
    localparam  OFFSET_drawY = 448;
    logic [4:0] new_drawX = (drawX - OFFSET_drawX);
    logic [4:0] new_drawY = (drawY - OFFSET_drawY);
    
    
    // internal register file
    logic [31:0] rf [31:0];
    
    always_comb begin
        for (int i = 0; i < 32; i++) begin
            img_buffer[i] = rf[i];
        end
    end
    
    
    always_ff @(posedge Clk) begin
        if (reset) begin
            for (int i = 0; i < 32; i++) begin
                rf[i] <= 32'h00000000;
            end
        end
        else if (left_click) begin
            rf[address_y][address_x] <= 1'b1;
        end
    end
    
    assign {ib_r, ib_g, ib_b} = {12{rf[new_drawY][new_drawX]}};
    
    
    
endmodule
