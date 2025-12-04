module controladora #(
  parameter DEBOUNCE_P = 300,
  parameter SWITCH_MODE_MIN_T = 5000, 
  parameter AUTO_SHUTDOWN_T = 30000
) (
  input wire clk, rst, 
  input logic infravermelho,
  input logic push_button, 
  output logic led, saida 
);

  logic A, B, C;
  logic enable; 

  submodulo_1 u_submodulo_1 (
    .clk(clk),
    .rst(rst),
    .a(A),
    .b(B),
    .c(C),
    .d(infravermelho),
    .enable_sub_3(enable), 
    .led(led),
    .saida(saida)
  );

  submodulo_2 #(
    .DEBOUNCE_P(DEBOUNCE_P),
    .SWITCH_MODE_MIN_T(SWITCH_MODE_MIN_T)
  ) u_submodulo_2 (
    .clk(clk),
    .rst(rst),
    .push_button(push_button),
    .A(A),
    .B(B)
  );

  submodulo_3 #(
  .AUTO_SHUTDOWN_T(AUTO_SHUTDOWN_T)
  ) u_submodulo_3 (
    .clk(clk),
    .rst(rst),
    .infravermelho(infravermelho),
    .enable(enable), 
    .C(C)
  );

endmodule

//modulo1
module submodulo_1(
  
input logic clk,
input logic	rst,
input logic a, 
input logic b,
input logic c,
input logic	d,
  
output logic enable_sub_3,
output 	logic led, 
output logic saida);

 enum logic [1:0] {
   L_DES_AUT,
   L_LIG_AUT,
   L_DES_MAN,
   L_LIG_MAN
  } estado;
  
always_ff @(posedge clk or posedge rst) begin
  if (rst == 1) begin
        estado <= L_DES_AUT;
        
    end else begin
		case (estado)
          
          L_DES_AUT: begin
            if (a) begin
              estado <= L_DES_MAN;
            end else if (d) begin 
              estado <= L_LIG_AUT; 
            end else begin
              estado <= L_DES_AUT;
            end 
          end
          
			L_LIG_AUT: begin
            	if (a) begin
              		estado <= L_DES_MAN;
            	end else if (c) begin
              		estado <= L_DES_AUT; 
            	end else begin
              		estado <= L_LIG_AUT; 
            	end
          	end
          
			L_DES_MAN: begin
            	if (a) begin
              		estado <= L_LIG_AUT; 
            	end else if (b) begin
              		estado <= L_LIG_MAN;
            	end else begin
              		estado <= L_DES_MAN;
                end
          	end
          
          	L_LIG_MAN: begin
            	if (a) begin
              		estado <= L_LIG_AUT; 
            	end else if (b) begin
              		estado <= L_DES_MAN;
          		end else estado <= L_LIG_MAN;
         		end
          

      endcase
   end
end

always_comb begin
	if (rst) begin
	  led = 0;
	  saida = 0;
	  enable_sub_3 = 0;
	end
  else case (estado)
  	L_DES_AUT: begin
  	led = 0;
 	 saida = 0;
     enable_sub_3 = 0;
    end
        
    L_LIG_AUT: begin
     led = 0;
     saida = 1;
     enable_sub_3 = 1; 
     end
        
    L_DES_MAN: begin
    led = 1;
    saida = 0;
    enable_sub_3 = 0;
    end
        
    L_LIG_MAN: begin
    led = 1;
    saida = 1;
    enable_sub_3 = 0;
    end
        
  endcase
end
  
  
endmodule
          
          
//modulo2
module submodulo_2 #(
    parameter DEBOUNCE_P = 300,
    parameter SWITCH_MODE_MIN_T = 5000
)(
    input logic clk, 
    input logic rst,
    input logic push_button,
    output logic A,
    output logic B
);

  enum logic [2:0] {
    INICIAL,
    DB,
    A_ESTADO,
    B_ESTADO,
    TEMP
  } estado;

  logic [15:0] Tp;
  logic reg_A, reg_B;

always_ff @(posedge clk or posedge rst) begin
  if (rst == 1) begin
     Tp <= 0;
     reg_A <= 0;
     reg_B <= 0;
     estado <= INICIAL;
   	end else begin
      case (estado)
        
        INICIAL: begin
          if (push_button == 1) begin
            estado <= DB;
				Tp<= 0;
          end else begin
            estado <= INICIAL;
				Tp<= 0;
            reg_A <= 0;
            reg_B <= 0;
          end
        end

        DB: begin
          if (Tp < DEBOUNCE_P) begin
            estado <= DB;
            Tp <= Tp + 1;
          end else if (!push_button) begin
            estado <= INICIAL; 
            Tp <= 0;
          end else begin
            estado <= B_ESTADO; 
          end
        end

        B_ESTADO: begin
          if (!push_button) begin
            estado <= TEMP;       
            Tp <= 0;
            reg_B <= 1;
          end else if (Tp >= SWITCH_MODE_MIN_T) begin            
            estado <= A_ESTADO; 
          end else begin
            estado <= B_ESTADO; 
            Tp <= Tp + 1;
          end
        end

        A_ESTADO: begin
          if (!push_button) begin 
            estado <= TEMP;        
            reg_A <= 1;
          end else begin
            estado <= A_ESTADO; 
          end
        end

        TEMP: begin                   
          reg_A <= 0; 
          reg_B <= 0;
          estado <= INICIAL;        
        end
        
        default: estado <= INICIAL;
      endcase
    end
  end


  always_comb begin
    case (estado)
      INICIAL: begin
        A = 0;
        B = 0;
      end

      DB: begin
        A = 0;
        B = 0;
      end

      B_ESTADO: begin
        A = 0;
        B = reg_B;
      end

      A_ESTADO: begin
        A = reg_A;
        B = 0;
      end

      TEMP: begin                  
        A = reg_A;  
        B = reg_B;  
      end

      default: begin
        A = 0;
        B = 0;
      end
    endcase
  end

endmodule  
    
          
//modulo3
          
module submodulo_3  #(
parameter AUTO_SHUTDOWN_T = 30000)

(input 		logic 	clk,
input		logic	rst,
input 		logic	enable,
input 		logic	infravermelho,
output 	logic 	C);

parameter size = 3;
enum logic [size-1:0] {
    INICIAL,
    CONTANDO,
    TEMP
} estado;

  logic [31:0] Tc;

always_ff @(posedge clk or posedge rst) begin 
	if (rst == 1) begin
    	estado <= INICIAL;
    	Tc <= 0;
	end else begin
      
		case(estado) 

          INICIAL: begin
            if(!infravermelho && enable) begin
              estado <= CONTANDO;
              Tc <= 0;
            end else begin
              estado <= INICIAL;
              Tc <= 0;
            end
          end
          
      	 	CONTANDO: begin
          	if (Tc >= AUTO_SHUTDOWN_T) begin
            	estado <= TEMP;
            	Tc <= 0;
          	end else if (infravermelho || !enable) begin
            	estado <= INICIAL; 
            	Tc <= 0;
          	end else begin
            	estado <= CONTANDO;
            	Tc <= Tc + 1;
          	end
           
        	end
        	TEMP: begin
          		estado <= INICIAL;
        	end
        	default: begin
          		estado <= INICIAL;
          		Tc <= 0; 
            end
      	endcase
    end
end 
        
        
        
always_comb begin
    case (estado)
      INICIAL: begin
        C = 0;
      end
      
      CONTANDO: begin
        if (Tc == AUTO_SHUTDOWN_T - 1) begin
          C = 1; 
        end else begin
          C = 0;
        end
      end
      
      TEMP: begin
        C = 1; 
      end
      
      default: begin
        C = 0;
      end
      
    endcase
  end

endmodule: submodulo_3  


