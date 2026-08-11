module firfilter #(parameter M = 16, WL = 16)(
    input clk, rst, 
    input signed [WL-1:0]x,
    output logic signed [WL-1:0]y
);


    logic signed [WL-1:0] xreg[0:M-1];  
    wire signed [WL*2-1:0]  xmult[0:M-1];
    logic signed [(WL*2)+$clog2(M)-1:0]add;

    integer i;

    always @(posedge clk or posedge rst) begin //delays z^-1 or creating x(n), x(n-1)...  
        if(rst) begin
            for(i=0; i<M; i=i+1)
                xreg[i] <= {(WL){1'b0}};
        end
        else begin
            xreg[0] <= x;
            for(i=0; i<(M-1); i=i+1)
                xreg[i+1] <= xreg[i];  
        end
    end
    
    `include "python/coeffhex.vh" //coefficients list from python script
  
    genvar j;
    generate    //multiplication x(n-k)* h(k)
        for ( j = 0; j < M; j=j+1)
            assign xmult[j] = xreg[j] * coeff[j]; 
    endgenerate

    always @(*) begin 
        add = 0;
        for (i = 0; i < M; i = i + 1) begin //addition of all multiplicated values 
            add = add + xmult[i] ;
        end
        //Saturate on overflowed Q1.15 values
         if((|add[(WL*2)+$clog2(M)-2:(WL*2)-2]) && 
              (add[(WL*2)+$clog2(M)-1]==1'b0) ) begin
             y = {1'b0,{(WL-1){1'b1}}};  //clamp to max value
         end
        else if((~&add[(WL*2)+$clog2(M)-2:(WL*2)-2]) && 
                (add[(WL*2)+$clog2(M)-1]==1'b1) ) begin
            y =  {1'b1,{(WL-1){1'b0}}}; //clamp to min value
        end
        else begin 
             y = {add[(WL*2)+$clog2(M)-1], add[(WL*2)-3:WL-1]};  //Q1.15 formatting
        end
    end

endmodule

