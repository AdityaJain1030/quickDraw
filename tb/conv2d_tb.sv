module convolver_tb;
    
    
    
    localparam N = 16;  // data size
    localparam k = 3;   
    localparam n = 4;   // input image dimension
	// Inputs
	
	
	logic clk = 0;
	
	
	always #5 clk = ~clk;    
	
	logic ce;
	logic [N-1:0] kernel_weights;
	logic global_rst;
	logic [N-1:0] data_i;
	
	logic [$clog2(k*k)-1:0] weights_addr;
	logic load_weights_en;
    
	// Outputs
	logic [N-1:0] conv_o;
	logic end_conv;
	logic valid_conv;
	// Instantiate the Unit Under Test (UUT)
	convolver #(.n(n),.k(k), .s(1), .N(N)) uut (
		.clk(clk), 
		.ce(ce), 
		.kernel_weights(kernel_weights), 
		.global_rst(global_rst), 
		.data_i(data_i), 
		.load_weights_en(load_weights_en),
		.weights_addr(weights_addr),
		.conv_o(conv_o), 
		.end_conv(end_conv), 
		.valid_conv(valid_conv)
	);
    
    initial begin
        ce <= 0;
        global_rst <= 1;
        repeat (5) @(posedge clk);
        global_rst <= 0;
        ce <= 1;
        load_weights_en <= 1;
        for (int i = 0; i < k * k; i++) begin
            weights_addr <= i;
            kernel_weights <= i;
            @(posedge clk);
        end
        load_weights_en <= 0;
        for (int i = 0; i < 16; i++) begin
            data_i <= i;
            @(posedge clk);
        end
        
        #100;
        $finish;
    end
endmodule



module convolver2_tb;
    logic           clk =0;
    logic            reset, ce;
    logic           conv_ready;
    always #5 clk = ~clk;
    
    localparam n = 32;
    localparam k = 3;
    localparam s = 1;
    localparam N = 4;
    
    convolver2#(.n(n), .k(k), .s(s), .N(N)) DUT (.*);   
    
    
    initial begin
        reset <= 1;
//        for (int i = 0; i < n; i++) begin
//            for (int j = 0; j < n; j++) begin
//                if (DUT.image_rf[i][j] == 1'b1) 
//                    $display("THis is i, j: %d %d", i, j);
//            end
//        end
//        $display("This is image rf: %d", DUT.image_rf[2][0]);
        repeat (3) @(posedge clk);
        reset <= 0;
        ce <= 1;
        repeat (1000) @(posedge clk);
        
        $finish;
    
    
    end

endmodule
