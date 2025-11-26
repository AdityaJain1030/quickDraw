
module input_buffer_tb;
    logic           Clk = 0;
    logic reset; 
    logic           left_click;
    logic [15:0]    mouseX, mouseY;
    logic [9:0]     drawX, drawY;
    logic [3:0]    ib_r, ib_g, ib_b;
    
    
    always #5 Clk = ~Clk;
    input_buffer DUT(.*);
    
    initial begin
        reset <= 1;
        repeat (3) @(posedge Clk);
        reset <= 0;
        mouseX <= 200;
        mouseY <= 120;
        drawX <= 224;
        drawY <= 300;
        repeat (2) @(posedge Clk);
        left_click = 1;
        repeat (3) @(posedge Clk);
        $finish;
    end
endmodule
