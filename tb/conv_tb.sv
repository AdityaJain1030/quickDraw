module conv_tb;

    localparam n = 4;    // n x n is input image/activation size
    localparam k = 3;    // k x k is kernel dimension (assume only square kernels)
    localparam f = 1;   // number of filters/out channels, we assume only one input channel
    localparam N = 4;  // data witdth
    localparam p = 1;    // padding, assumed to be 1
    
    
    localparam test_folder_name = "convtest1_4_1/";
    
    localparam W_MEMFILE = {"C:/Users/NODDL/quickDraw/test_vectors/conv_test/", test_folder_name, "conv_weights.txt"};
    localparam B_MEMFILE = {"C:/Users/NODDL/quickDraw/test_vectors/conv_test/", test_folder_name, "conv_bias.txt"};
    
    //                        .MEMFILE(MEMFILE)) linear_weights (
    
    // CHANGE ME
    // 2 flat_dim, 3 classes
    
    logic               clk = 0;
    always #5 clk = ~clk;
    logic           reset, ce;
    logic [n-1:0]   img_in [n];
    logic           img_in_valid;
    logic           img_in_ready;   // convolver ready to accept a image
    

    logic           conv_ready;     // whether or not the next stage is ready to accept a convolution          
    logic           conv_valid;
    logic [N-1:0]   layer_output [n*n];
    
    
   
    
    
    int fd;
    
    localparam path = {"C:/Users/NODDL/quickDraw/test_vectors/conv_test/", test_folder_name};
    localparam prebias_out = {path, "gen_raw_conv_output.txt"};
    localparam postbias_out = {path, "gen_raw_conv_postbias_output.txt"};
    localparam clamped_out = {path, "gen_clamp_output.txt"};    // clamped with bias
    localparam input_file = {path, "conv_input.txt"};
    
    // temporary vector to hold all of the read memb
    logic temp_vec_in [n*n];
    initial begin
        $readmemb(input_file, temp_vec_in);
        for (int i = 0; i < n*n; i++) begin
            img_in[i/n][i%n] = temp_vec_in[i];
        end
    end
    
    
    
    convolver2 #(n, k, f, N, p, W_MEMFILE, B_MEMFILE) DUT (.*);
    
    
    // number of filters already sepcified at top as gloabl
    task automatic test1(input int filter_num);
        int temp1, temp2;
        while (img_in_ready != 1'b1)
            @(negedge clk);
        img_in_valid <= 1'b1;
        repeat (3) @(negedge clk);
        img_in_valid <= 1'b0;
        
        if (filter_num == f-1) begin
            while (conv_valid != 1'b1) begin
                @(negedge clk);
            end
            $display("ETNERED EHRE!");
            fd = $fopen(prebias_out, "w");
            if (fd == 0) begin
                $error("Could not open file!");
                $finish;
            end
            
            for (int i = 0; i < n*n; i++) begin
                $fwrite(fd, "%b\n", DUT.raw_conv_output[i]);
            end
            $fclose(fd);
            
            fd = $fopen(postbias_out, "w");
            if (fd == 0) begin
                $error("Could not open file!");
                $finish;
            end
            
            for (int i = 0; i < n*n; i++) begin
                $fwrite(fd, "%b\n", DUT.conv_bias_out[i]);
            end
            $fclose(fd);   
            
            
            fd = $fopen(clamped_out, "w");
            if (fd == 0) begin
                $error("Could not open file!");
                $finish;
            end
            
            for (int i = 0; i < n*n; i++) begin
                $fwrite(fd, "%b\n", DUT.layer_output[i]);
            end
            $fclose(fd); 
            
            
            repeat (3) @(posedge clk);
            conv_ready <= 1'b1;
            repeat (3) @(posedge clk)
            conv_ready <= 1'b0; 
        end
        
        
    endtask



    initial begin
        reset <= 1;
        repeat (3) @(negedge clk);
        reset <= 0;
        test1(0);
        #30;
        $finish;
    
    
    end

endmodule
