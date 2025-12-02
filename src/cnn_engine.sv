// we assume c_in = 1
/*


Instead of parallel we will do 1 whole filter at a time until we reach the matrix multiplication

basically our whole model. It will take in 32x32 input image and output will be a predicted class
parameter num_classes = 30,
    parameter flat_dim = 64,
    parameter DW = 4,
    parameter num_filters = 32,
    parameter MEMFILE = ""
*/
module cnn_engine #(
    parameter n = 4,    // input image size (32x32)
    parameter k = 3,    // convolution kernel window (3x3)
    parameter f = 32,   // number of filters we will have
    parameter N = 4,    // also DW (data width)
    parameter p = 1,
    parameter w = 4,    // window size for pooling (4x4)
    parameter W_MEMFILE_CONV = "C:/Users/NODDL/quickDraw/test_vectors/conv_test/synth_test/conv_weights.txt",
    parameter B_MEMFILE_CONV = "C:/Users/NODDL/quickDraw/test_vectors/conv_test/synth_test/conv_bias.txt",
    parameter MULT_MEMFILE = ""                 // multiplciation memfile, includes both bias and weights
)(
    input       logic           clk, reset, ce,
    input       logic           
);
    
    
    
    
    
    
    
    
    
endmodule