module mult_unit_tb;
    localparam num_classes = 30;
    localparam flat_dim = 64;
    localparam DW = 4;
    localparam num_filters = 32;
    
    //                        .MEMFILE(MEMFILE)) linear_weights (
    
    // CHANGE ME
    // 2 flat_dim, 3 classes
    localparam test_folder_name = "mult_test2_32F_64_30/";
    
    localparam MEMFILE = {"C:/Users/NODDL/quickDraw/test_vectors/mult_test/", test_folder_name, "weights.txt"};
    
    logic               clk = 0;
    always #5 clk = ~clk;
    logic  ce, rst;
    
    // input vector handshake signals
    logic [DW-1:0]      vec_in [flat_dim];
    logic               vec_in_valid;
    logic               vec_in_ready; 
    
    // handshake singals for the multiplication happening in between we will do 32 filter multiplcaitons
    logic               filter_mult_complete;
    
    
    // output prediction handshake signals (technically it will always be ready for an output anyways?
    logic               out_ready;
    logic               out_valid;    
    
    
    logic [$clog2(num_classes)-1:0] predicted_class;
    
    mult_unit#(num_classes, flat_dim, DW, num_filters, MEMFILE) DUT (.*);
    
    
    int fd;
    
    localparam path = {"C:/Users/NODDL/quickDraw/test_vectors/mult_test/", test_folder_name};
    localparam prebias_out = {path, "gen_prebias_output.txt"};
    localparam postbias_out = {path, "gen_postbias_output.txt"};
    
    
    localparam input_file = {path, "input.txt"};
    
    // temporary vector to hold all of the read memb
    logic [DW-1:0] temp_vec_in [flat_dim*num_filters];
    initial begin
        $readmemb(input_file, temp_vec_in);
    end
    
    
    
    
    
    
    // number of filters already sepcified at top as gloabl
    task automatic test1(input int filter_num);
        int temp1, temp2;
        for (int i = 0; i < flat_dim; i++) begin
            vec_in[i] <= temp_vec_in[(filter_num)*flat_dim + i];
        end
        while (vec_in_ready != 1'b1)
            @(negedge clk);
        vec_in_valid <= 1'b1;
        repeat (3) @(negedge clk);
        vec_in_valid <= 1'b0;
        
        if (filter_num == num_filters-1) begin
            while (out_valid != 1'b1) begin
                @(negedge clk);
            end
            $display("ETNERED EHRE!");
            fd = $fopen(prebias_out, "w");
            if (fd == 0) begin
                $error("Could not open file!");
                $finish;
            end
            
            for (int i = 0; i < num_classes; i++) begin
                $fwrite(fd, "%b\n", DUT.temp_accumulator[i]);
            end
            $fclose(fd);
            
            fd = $fopen(postbias_out, "w");
            if (fd == 0) begin
                $error("Could not open file!");
                $finish;
            end
            
            for (int i = 0; i < num_classes; i++) begin
                $fwrite(fd, "%b\n", DUT.argmax_vec_in[i]);
            end
            $fclose(fd);   
            repeat (3) @(posedge clk);
            out_ready <= 1'b1;
            repeat (3) @(posedge clk)
            out_ready <= 1'b0; 
        end
        
        
    endtask
    
    
    
    
    initial begin
        rst <= 1;
        repeat (3) @(negedge clk);
        rst <= 0;
//        vec_in_valid <= 1'b1;
//         $display("asd!");
//        $readmemb(input_file, vec_in);
//        repeat (5) @(negedge clk);
//        vec_in_valid <= 1'b0;
//        while (out_valid != 1'b1) begin
//            @(negedge clk);
//        end
//        $display("REACHED!");
//        #30;
        
        for (int i = 0; i < num_filters; i++) begin
            $display("Iteration i: %d", i);
            test1(i);
        end
        
        
        
        
        $finish;
        
    end
    
    
    
    
    
endmodule