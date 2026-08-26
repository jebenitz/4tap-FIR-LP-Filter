`timescale 1us/1ps

module firfilter_tb();

    parameter M = 16;
    parameter WL = 16;
    localparam clk_hT = 5;  
    localparam clk_T = 2*clk_hT; // clock frequency = sampling frequency = 100kHz 

    localparam real PI = 3.141592653589793;

    logic clk, rst;
    logic signed [WL-1:0]x;
    logic signed [WL-1:0]y;

    firfilter #(M,WL) DUT(
        .clk(clk),
        .rst(rst),
        .x(x),
        .y(y)
    );

    //clock start
    initial
        clk = 0;
    always  
	    #(clk_hT) clk = ~clk; 
    

    //================[Signal testing] ==================

    //task trigger the reset and keep the signal for one clock period
    task  reset (); 
       rst = 1;
       #(clk_T) rst = 0;
    endtask

    //creates the highest value at x for a clock period 
    task impulse ();
        x= 0;
        #(clk_T) x= {1'b0,{(WL-1){1'b1}}};
        #(clk_T) x = 0;
    endtask
    
    //Unitary step function
    task step();
        x=0;
        #(clk_T) x= {1'b0,{(WL-1){1'b1}}};
    endtask

    // Creates a sine function that fits in a M-taps shift
    //Clamps when function reaches its max. value or sineval = 1.0
    real n, sineval;
    int sineround;
    task sinusoid();
        x=0;
        for (int i=0; i<M+1; i=i+1) begin
            n=i;
            sineval= $sin(((2*PI)/M)*n)* 2**(WL-1); 

            if(sineval >= 2**(WL-1))
                sineround = int'(2**(WL-1) - 1); 
            else
                sineround = int'(sineval);

            x = sineround;
            #(clk_T);
        end
    endtask

    //Random signal case
    task random();
        x=0;
        for (int i=0; i<M; i=i+1) begin
           x= $urandom & {(WL){1'b1}};  //for WL with less than 32-bits
            #(clk_T);
        end
    endtask 


    initial begin
        reset();

        impulse();
        #(M*clk_T)
        reset();

        step();
         #(M*clk_T)
        reset();
	  
        sinusoid();
        #(clk_T)
        reset();

      
        random();
        #(clk_T)
        reset();

        #(3*clk_T)
        $info("Completed with %d errors", errors);
        $finish;
    end


    //==============[reference model] ================

    `include "../python/coeffhex.vh" 

    logic signed [WL-1:0] xhh[0:M]; //holds x(n-k) 

    //casting to real to compare values
    real xh[0:M-1]; 
    real xmul[0:M-1]; 
    real addh=0;
  	real y_r;
    
  	int signed addceal; 

    int errors;
  	int i;

    //copy of xreg register values	


    always @(posedge clk or posedge rst) begin   
        if(rst) begin
            for(i=0; i<M; i=i+1)
                xhh[i] <= '0;
           
        end
        else begin
            xhh[0] <= x;
            for(i=0; i<(M-1); i=i+1)
                xhh[i+1] <= xhh[i];  
        end
    end

  //multiplication and addition
    always @(posedge clk) begin 
        for(integer j=0; j<M; j=j+1) begin
            xh[j]= xhh[j]; //cast to real
            xmul[j] = (xh[j]*coeff[j])/2**(WL-1);
            addh = addh + xmul[j];
        end

        addceal = int'($floor(addh));
  
        y_r = y; //cast to real
   
        // $display("[TEST] Expected %d got %d", addceal, y);
   
        if(addceal >= 2**(WL-1) || addceal < -2**(WL-1))
            $display("[OVERFLOW] -> Val. %d Clamped to max/min %d ", addceal,y_r);
   
        else if(!(addceal <= (y_r +1) && addceal >= (y_r -1))) begin
            $display("[MISMATCH] Expected %d got %d", addceal, y_r);

           //signal debugging verborose
	       // for(integer j=0; j<M; j=j+1)   
             //   $display("xh[%d] = %d --- x[%d] = %d read x = %d ",j, xhh[j],j xmul[j],x);
             
            errors = errors +1;
        end
   
        for(integer j=0; j<M; j=j+1) 
            xmul[j] = 0;
        addh=0.0;
   
    end
  
    //=========[Wave Forms]==============
    //EPWave format
    initial begin 
      $dumpfile("waveforms.vcd");
	  $dumpvars(0,DUT);
    end

    //VCS format
    /*initial begin 
      $fsdbDumpfile("waveforms.fsdb");
	    $fsdbDumpvars(0,DUT,"+all");
    end*/

endmodule

