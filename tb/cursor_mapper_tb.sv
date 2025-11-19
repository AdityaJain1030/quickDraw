
module cursor_mapper_tb;
    logic           clk =0;
    logic reset;
    logic [15:0]    mouseX, mouseY;
    logic           left_click;
    logic [9:0]     DrawX, DrawY;
    logic [3:0]     cm_r, cm_g, cm_b;  
    
    logic [31:0]    debug0_gpio, debug1_gpio;
    
    cursor_mapper #(.C_INIT_FILE("NONE"),   
    .C_LOAD_INIT_FILE(0),   
    .C_DEFAULT_DATA(0)) DUT(.clk_100MHz(clk), .*);     
    
    always #5 clk = ~clk;
    
    
    initial begin
        reset <= 1'b1;
        @(posedge clk);
        reset <= 1'b0;
        repeat (19250) @(posedge clk);
        mouseX <= 30;
        mouseY <= 240;
        DrawX <= 30;
        DrawY <= 30;
        left_click <= 1;
        @(posedge clk);
        left_click <= 0;
        mouseX <= 4;
        mouseY <= 4;
        @(posedge clk);
        DrawX <= 4;
        DrawY <= 4;
        @(posedge clk);
        left_click <= 1;
        @(posedge clk);
        DrawX <= 30;
        DrawY <= 0;
        //repeat (200000) @(posedge clk);
        #30;
        $finish;
    
    
    end

endmodule
