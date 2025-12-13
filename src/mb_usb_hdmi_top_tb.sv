
module mb_hdmi_top_test_tb;
    logic Clk = 0;
    always #5 Clk = ~Clk;
    logic reset_ah;
    logic [7:0] keycode0_gpio;
    logic [31:0] debug0_gpio, debug1_gpio;
    logic [31:0]                        model_input_hdmi [31:0];
    mb_usb_hdmi_top_test DUT (.*);
    
    
    logic [31:0]                        model_input [31:0];
    logic [$clog2(30)-1:0]                model_output_ext;    // model_output_ext to outside world   
    logic clk;
    logic rst, ce;
    
    assign clk = Clk;
    assign rst = reset_ah;
    model_predictor DUT2 (.*);
    
    localparam cycles = 400_000;
//    initial begin
//        $readmemb("C:/Users/NODDL/quickDraw/test_vectors/test_inputs/bitmap_hammer_10.txt", model_input);
//    end
    
    
    
    
//    always_ff @(posedge Clk) begin
//        for (int i = 0; i < 32*32; i++) begin
//            if (DUT.model_pred_inst.cnn_engine_inst.layer_output[i] != DUT2.cnn_engine_inst.layer_output[i]) begin
//            $display("Incorrect CONV OUTPUT!: Time: %0t, Index: %0d, DUT: %0h, DTU2: %0h", $time, i, DUT.model_pred_inst.cnn_engine_inst.layer_output[i], DUT2.cnn_engine_inst.layer_output[i]); 
            
//            end
//        end
//    end
    
    
    mb_usb_hdmi_top DUT_TOP (.Clk(Clk), .reset_rtl_0(reset_ah));
    
    
    initial begin
        
        reset_ah <= 1;
        repeat (3) @(negedge Clk);
        reset_ah <= 0;
//        $readmemb("C:/Users/NODDL/quickDraw/test_vectors/specific_tests/specific_test/image1.txt", model_input);
//        $readmemb("C:/Users/NODDL/quickDraw/test_vectors/specific_tests/specific_test/image1.txt", model_input_hdmi);
//        $readmemb("C:/Users/NODDL/quickDraw/test_vectors/specific_tests/specific_test/image1.txt", DUT_TOP.model_input);
        $readmemb("C:/Users/NODDL/quickDraw/test_vectors/original_weights/MNIST_WEIGHTS2/3_56_8_24_9_15.txt", model_input);
        $readmemb("C:/Users/NODDL/quickDraw/test_vectors/original_weights/MNIST_WEIGHTS2/3_56_8_24_9_15.txt", model_input_hdmi);
          $readmemb("C:/Users/NODDL/quickDraw/test_vectors/original_weights/MNIST_WEIGHTS2/3_56_8_24_9_15.txt", DUT_TOP.model_input);
        ce <= 1;
        keycode0_gpio <= 5;
        while (DUT.model_pred_inst.model_output_valid != 1'b1)
            @(negedge Clk);
        $readmemb("C:/Users/NODDL/quickDraw/test_vectors/specific_tests/specific_test/bird63_eyeglass56_baseball36.txt", model_input);
        $readmemb("C:/Users/NODDL/quickDraw/test_vectors/specific_tests/specific_test/bird63_eyeglass56_baseball36.txt", model_input_hdmi);
        $readmemb("C:/Users/NODDL/quickDraw/test_vectors/specific_tests/specific_test/bird63_eyeglass56_baseball36.txt", DUT_TOP.model_input);
        #50;
        while (DUT.model_pred_inst.model_output_valid != 1'b1)
            @(negedge Clk);
        #500;
        $finish;
    
    end
    

endmodule


module mb_usb_hdmi_top_test(
    
        input   logic Clk, reset_ah,
        input   logic [7:0] keycode0_gpio,
        output  logic [31:0] debug0_gpio, debug1_gpio,
        input   logic [31:0] model_input_hdmi [31:0]
    );
    
    
    logic [31:0] model_test_input [31:0];
    
    
    
    // changing to modfel_test_input to test stuff
    model_predictor model_pred_inst (.clk(Clk), .rst(reset_ah), .ce(1'b1), .model_input(model_input_hdmi), .model_output_ext(debug0_gpio[4:0]));
    
    
    
    logic [$clog2(32)-1:0] input_addr_counter;
    
    logic [31:0] apple_input;
    logic [31:0] hammer_input;
    
    always_ff @(posedge Clk) begin
        if (reset_ah) begin
            for (int i = 0; i < 32; i++) begin
                model_test_input[i] <= '0;
            end
        end
        else if (keycode0_gpio[7:0] >= 8'h3) begin
            model_test_input[input_addr_counter] <= hammer_input;
        end
        else begin
            model_test_input[input_addr_counter] <= apple_input;
        end
    end
    
    always_ff @(posedge Clk) begin
        if (reset_ah) begin
            input_addr_counter <= '0;
        end
        else if (input_addr_counter == 31) begin
            input_addr_counter <= 0;
        end
        else begin
            input_addr_counter <= input_addr_counter + 1;
        end
    end
    
    custom_bram #(.ADDR_W($clog2(32)), .DATA_W(32), .MEMFILE("C:/Users/NODDL/quickDraw/test_vectors/test_inputs/bitmap_apple_0.txt")) APPL_BRAM(
        .clk(~Clk),
        .en(1'b1),
        .addr(input_addr_counter),
        .dout(apple_input)
    );
    
    custom_bram #(.ADDR_W($clog2(32)), .DATA_W(32), .MEMFILE("C:/Users/NODDL/quickDraw/test_vectors/test_inputs/bitmap_hammer_10.txt")) HAMMER_BRAM(
        .clk(~Clk),
        .en(1'b1),
        .addr(input_addr_counter),
        .dout(hammer_input)
    );
    
    
    
    
    //assign debug0_gpio[31:5] = model_test_input[0][31:5];
    assign debug1_gpio = model_test_input[3];
//    genvar k;
//    generate
//        for (k = 0; k < 32; k++) begin
//            assign debug1_gpio[k] = model_test_input[k][3]; // assing row 3, 0 indexed
//        end
//    endgenerate
endmodule
