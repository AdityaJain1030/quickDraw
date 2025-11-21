/*

Maps wherever cursor is to BRAM as well as outputs current value of

Main design is to have multiple BRAM and then select using MUX!

Main drawing background thingy

Different than dynamic sprites

We want persistnet drawings. So we need a true framebuffer

want our BRAM to be clocked at 100MHz, and since drawX, drawY change at 25 mHZ we are good!
*/
module cursor_mapper(
        input   logic           clk_100MHz, reset,
        input   logic [15:0]    mouseX, mouseY,
        input   logic           left_click,
        input   logic [9:0]     DrawX, DrawY,
        output  logic [3:0]     cm_r, cm_g, cm_b,
        output   logic [31:0]    debug0_gpio, debug1_gpio   
    );
    typedef enum logic [1:0] {IDLE, CLEARING, GAMEPLAYING, INVALID} state;
    state state_c, state_n; 
    
    logic [14:0] counter, counter_n;
    always_ff @(posedge clk_100MHz) begin
        if (reset) begin
            counter <= '0;
        end
        else
            counter <= counter_n;
    
    end
    
    // debug output
    assign debug0_gpio[1:0] = state_c;
    assign debug0_gpio[31:17] = counter;    // oriignlal was 20:0
    
    
    
    
    
    always_comb begin
        case (state_c)
            CLEARING: counter_n = counter + 1;
            GAMEPLAYING: counter_n = 15'h04B00;
            IDLE: counter_n = '1;
            default: counter_n = 15'h5;
        endcase
    end
    
    
    
    always_ff @(posedge clk_100MHz) begin
        if (reset) begin
            state_c <= CLEARING;         /// testing this :(
        end
        else
            state_c <= state_n;
    
    end
    
    
    /*
        Next state logic
    */
    always_comb begin
        case (state_c)
            IDLE: state_n = GAMEPLAYING;
            CLEARING: begin
                if (counter >= 15'h4B00)
                    state_n = GAMEPLAYING;
                else
                    state_n = CLEARING;
            end
            GAMEPLAYING: state_n = GAMEPLAYING;
            default: state_n = INVALID;     // should not enter here
        endcase
    end
    
    /*
    
        Port A for mouseX, mouseY to write, Port B for reading for DrawX, DrawY
        
        Assume mouseX, mouseY inputs are [0, 640), [0, 480) 
    */
    logic [14:0] tempa;
    logic [7:0] offsetX_m;
    logic [7:0] offsetY_m;
    assign offsetX_m = mouseX[9:2];
    assign offsetY_m = mouseY[9:2];
    assign tempa = ((offsetY_m << 7) + (offsetY_m << 5)) + offsetX_m;   // offsetY_m * 160 + offsetX_m
    logic [14:0] addra;
    
    // if we are clearing then we do not set it to tempa but rather the counter.
    assign addra = (state_c == CLEARING) ? counter : tempa;
    
    assign debug0_gpio[16:2] = addra;
    
    logic [15:0] dina;
    assign dina = (state_c == CLEARING) ? 16'h0 : 16'hFFFF;
    
    
    
//    logic lc_sync1, lc_sync2;
//    always_ff @(posedge clk_100MHz) begin
//        lc_sync1 <= left_click;     // left click
//        lc_sync2 <= lc_sync1;       //stable
//    end
    
    
    logic [1:0] wea;
    assign wea = (state_c == CLEARING || left_click) ? 2'b11 : 2'b00;
    //logic [31:0] dina;
    
    
    
    
    logic [14:0] tempb;
    logic [7:0] offsetX_d;
    logic [7:0] offsetY_d;
    assign offsetX_d = DrawX[9:2];
    assign offsetY_d = DrawY[9:2];
    assign tempb = ((offsetY_d << 7) + (offsetY_d << 5)) + offsetX_d;   // offsetY_m * 160 + offsetX_m
    logic [14:0] addrb;
    assign addrb = tempb;
    
    logic [15:0] doutb;
    
    
    assign debug1_gpio[0] = 1'b1;
    assign debug1_gpio[16:1] = dina;
    assign debug1_gpio[18:17] = wea;
    assign debug1_gpio[19] = left_click;
    assign debug1_gpio[31:20] = {cm_r, cm_g, cm_b};
    
    
    
    // outputs 16 bit value 4x4 square. We set the stroke size to be 4x4
    blk_mem_gen_0 drawing_buffer(
                                 .addra(addra),
                                 .clka(clk_100MHz),
                                 .dina(dina),                 // will always be drawing black for now
                                 .douta(),
                                 .ena(1'b1),
                                 .wea(wea),
                                 .addrb(addrb),
                                 .clkb(clk_100MHz),
                                 .dinb('0),
                                 .doutb(doutb),
                                 .enb(1'b1),
                                 .web('0)
                                 );
    
    logic [3:0] block_index;
    assign block_index = (DrawY[1:0] << 2) + DrawX[1:0];
    
    int distX, distY;   // we take radius = 4 pixels
    assign distX = DrawX - mouseX;
    assign distY = DrawY - mouseY;
    
    always_comb begin
//        if (state_c == CLEARING)
//            {cm_r, cm_g, cm_b} = '0;
//        else if (-4 <= distX && distX <= 4 && -4 <= distY && distY <= 4)
//            {cm_r, cm_g, cm_b} = '1;
//        else
        if (-4 <= distX && distX <= 4 && -4 <= distY && distY <= 4)
                {cm_r, cm_g, cm_b} = '1;
        else
                {cm_r, cm_g, cm_b} = {12{doutb[block_index]}};
    end
    
    
    
endmodule
