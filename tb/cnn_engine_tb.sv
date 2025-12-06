
// comment out if you dont want itnermedaite values
`define cnn_unit_test;
module cnn_engine_tb;
    
    localparam test_folder_name = "test5/";
    localparam test_type = "full_test/";    // can be full_test or conv_test 
    localparam path = {"C:/Users/NODDL/quickDraw/test_vectors/", test_type, test_folder_name};
    
    
    localparam W_MEMFILE_CONV = {path, "w_conv.txt"};
    localparam B_MEMFILE_CONV = {path, "b_conv.txt"};
    localparam MULT_MEMFILE = {path, "w_fc.txt"};
    
    //localparam input_file = {path, "test_input_img_packed.txt"};
    localparam input_file = "C:/Users/NODDL/quickDraw/test_vectors/specific_tests/specific_test/test_input_img_packed.txt";
    
    logic                               clk = 0;
    logic rst, ce;
    logic [31:0]                        model_input [31:0];
    logic                               model_output_ready;     // ready to take in the model output
    logic [$clog2(30):0]                model_output;
    logic                               model_output_valid;
    
    always #5 clk = ~clk;
    
    integer cycle_count;
    
    always @(posedge clk) begin
        if (rst)
            cycle_count <= 0;
        else
            cycle_count <= cycle_count + 1;
    end
    
    
    initial begin
        $readmemb(input_file, model_input);
        #10000; // delay 10,000 then change model_input and see what happens
        //$readmemb("C:/Users/NODDL/quickDraw/test_vectors/test_inputs/bitmap_hammer_10.txt", model_input);
    end
    
    
    
    cnn_engine DUT(.*);
    
    localparam layer1_conv_raw = {path, "test_layer1_conv_raw_gen.txt"};
    localparam layer1_clamped = {path, "test_layer1_clamped_gen.txt"};
    localparam layer1_pool = {path, "test_layer1_pool_gen.txt"};
    localparam layer2_fc_final = {path, "test_layer2_fc_final_gen.txt"};
    localparam test_result_argmax = {path, "test_result_argmax_gen.txt"};
    
     string wp; //write permission
     int fd;
     task automatic test1;
        int filter_num = 0;
    
        while (model_output_valid != 1'b1) begin
            if (filter_num == 0) begin
                wp = "w";
            end
            else
                wp = "a";
            @(negedge clk);
            `ifdef cnn_unit_test
            if (DUT.conv_ready && DUT.conv_valid) begin
                $display("Filter num: %0d", filter_num);
                
                
                fd = $fopen(layer1_conv_raw, wp);
                if (fd == 0) begin
                    $error("Could not open file!");
                    $finish;
                end
                
                for (int i = 0; i < 32*32; i++) begin
                    $fwrite(fd, "%b\n", DUT.conv_inst.raw_conv_output[i]);
                end
                $fclose(fd);
                
                
                fd = $fopen(layer1_clamped, wp);
                for (int i = 0; i < 32*32; i++) begin
                    $fwrite(fd, "%b\n", DUT.layer_output[i]);
                end
                $fclose(fd);
            end
            if (DUT.activation_out_valid && DUT.activation_out_ready) begin
                // pooler
                $display("Time: %0t", $time);
                fd = $fopen(layer1_pool, wp);
                for (int i = 0; i < 8*8; i++) begin
                    $fwrite(fd, "%b\n", DUT.activation_out[i]);
                end
                $fclose(fd);
                filter_num++; // update FILTEER NUM HERE!
            end  
            `endif
        end
        repeat (3) @(negedge clk);
        fd = $fopen(layer2_fc_final, "w");
        if (fd == 0) begin
            $error("Could not open file!");
            $finish;
        end
        
        for (int i = 0; i < 30; i++) begin
            $fwrite(fd, "%b\n", DUT.mult_inst.argmax_vec_in[i]);
        end
        $fclose(fd); 
        
        
        
        
        fd = $fopen(test_result_argmax, "w");
        if (fd == 0) begin
            $error("Could not open file!");
            $finish;
        end
        
        $fwrite(fd, "Index: %0d\n", model_output);
        $fwrite(fd, "Value: %0d\n", DUT.mult_inst.argmax_inst.stage[$clog2(30)][0]);
        $fclose(fd); 
        
        model_output_ready <= 1;
        @(negedge clk);
        model_output_ready <= 0;
        @(negedge clk);
    endtask
    
    
    initial begin
        rst <= 1;
        ce <= 1;
        model_output_ready <= 0;
        repeat (3) @(negedge clk);
        rst <= 0;
        repeat (1) @(negedge clk);
        
        test1;
        $display("Number of cycles for predicton: %0d", cycle_count);
        $finish;
    
    end
    
    
    
    
    
    
endmodule
