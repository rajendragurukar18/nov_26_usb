module      transmiting_controller                      (


    input   logic           clk                         ,
    input   logic           rst_n                       ,
    input   logic           endpoint_stalled            ,
    input   logic           pid_valid                   ,
    input   logic           is_pid_in_i                 ,
    input   logic           is_pid_out_i                ,
    input   logic           is_pid_setup                ,
    input   logic           is_pid_ping                 ,
    input   logic   [1:0]   speed                       ,
    input   logic   [1:0]   transaction_type            ,
    input   logic           endpoint_nyet               ,
    input   logic           sync_error                  ,
    input   logic           stuff_error                 ,
    input   logic           pid_error                   ,
    input   logic           crc5_error                  ,
    input   logic           crc16_error                 ,
    input   logic           data_last                   ,
    input   logic           space_available             ,
    input   logic           data_available              ,
    input   logic           data_valid                  ,
    input   logic           bt_timeout                  ,

    output  logic           send_data_pid               ,
    output  logic           send_data_packet            ,
    output  logic           send_crc_byte0_packet       ,
    output  logic           send_crc_byte1_packet       ,
    output  logic           send_ack_packet             ,
    output  logic           send_nack_packet            ,
    output  logic           send_stall_packet           ,
    output  logic           send_nyet_packet            ,
    output  logic           tx_byte_valid               ,
    output  logic           tx_byte_start               ,
    output  logic           tx_byte_end                 ,
    output  logic           data_request                ,
    output  logic           data_ready                  ,
    output  logic           crc_initialize              ,
    output  logic           is_in_transaction           


)                                                       ;



localparam  ISOCHRONUS  =   2'b11   ;
localparam  HIGH_SPEED  =   2'b10   ;


typedef enum logic  [3:0]   {

    IDLE                            ,
    IN_TRANSACTION                  ,
    OUT_TRANSACTION                 ,
    SET_UP                          ,
    PING                            ,
    ISSUE_DATA_REQUEST              ,
    NACK                            ,
    ACK                             ,
    STALL                           ,
    NYET                            ,
    ISSUE_DATA_READY                ,
    TRANSMITT_DATA                  ,
    SEND_CRC_LSB                    ,
    SEND_CRC_MSB                    

    }   state_t                     ;


state_t     present_state, next_state   ;

logic   is_isochronus       ;
logic   is_high_speed       ;


assign  is_isochronus       =   ( transaction_type  ==  ISOCHRONUS )                ;
assign  is_high_speed       =   ( speed             ==  HIGH_SPEED )                ;


always_ff@(posedge clk or negedge rst_n)
begin

    if(!rst_n)
        present_state   <=  IDLE        ;
    else
        present_state   <=  next_state  ;

end



always_comb
begin

    case(present_state)

        IDLE :  begin

            if(pid_valid) begin

                case({is_pid_in_i,is_pid_out_i,is_pid_setup,is_pid_ping})

                    4'b1000 : next_state =  IN_TRANSACTION  ;
                    4'b0100 : next_state =  OUT_TRANSACTION ;
                    4'b0010 : next_state =  SET_UP          ;
                    4'b0001 : next_state =  PING            ;
                    default : next_state =  IDLE            ;

                endcase

            end

            else
                    next_state  =   IDLE        ;

            end

        
            IN_TRANSACTION  : begin

                if((is_isochronus && (sync_error || stuff_error || pid_error || crc5_error || endpoint_stalled || ~data_available)) || (sync_error || stuff_error || pid_error || crc5_error ))
                    next_state  =   IDLE            ;

                else if(endpoint_stalled)
                    next_state  =   STALL           ;

                else if(~data_available)
                    next_state  =   NACK            ;

                else
                    next_state = ISSUE_DATA_REQUEST ;

            end


            ISSUE_DATA_REQUEST  : begin

                if(bt_timeout)
                    next_state  =   IDLE                ;    

                else if(data_valid)
                    next_state  =   ISSUE_DATA_READY    ;

                else
                    next_state  =   ISSUE_DATA_REQUEST  ;

            end


            ISSUE_DATA_READY : begin

                next_state  =   TRANSMITT_DATA  ;

            end


            TRANSMITT_DATA : begin

                if(data_last)
                    next_state  =   SEND_CRC_LSB    ;

                else
                    next_state  =   TRANSMITT_DATA  ;

            end


            SEND_CRC_LSB : begin

                next_state  =   SEND_CRC_MSB ;

            end


            SEND_CRC_MSB : begin

                next_state  =   IDLE    ;

            end


            OUT_TRANSACTION : begin
    
                    if(is_isochronus || sync_error || stuff_error || pid_error || crc16_error || crc5_error)
                            next_state  =   IDLE    ;

                    else if(is_high_speed && endpoint_nyet)
                            next_state  =   NYET    ;

                    else if( endpoint_stalled)
                            next_state  =   STALL   ;

                    else if(~space_available) 
                            next_state  =   NACK    ;

                    else
                            next_state  =   ACK     ;
            end


            SET_UP  :   begin

                if(sync_error || stuff_error || pid_error || crc16_error)
                    next_state  =   IDLE    ;

                else
                    next_state  =   ACK     ;

            end


            PING : begin

                if(sync_error || stuff_error || pid_error || crc5_error)
                    next_state  =   IDLE    ;

                else if(~space_available)
                    next_state  =   NACK    ;

                else if(endpoint_stalled)
                    next_state  =   STALL   ;

                else
                    next_state  =   ACK     ;

            end

            default : begin

                    next_state  =   IDLE        ;

            end

        endcase

    end



always_comb
begin

    case(present_state)
        
        IDLE : begin

            send_data_pid           =   1'b0    ;   
            send_data_packet        =   1'b0    ;
            send_crc_byte0_packet   =   1'b0    ;
            send_crc_byte1_packet   =   1'b0    ;
            send_ack_packet         =   1'b0    ;
            send_nack_packet        =   1'b0    ;
            send_stall_packet       =   1'b0    ;
            send_nyet_packet        =   1'b0    ;   
            tx_byte_valid           =   1'b0    ;    
            tx_byte_start           =   1'b0    ;      
            tx_byte_end             =   1'b0    ;
            data_request            =   1'b0    ;
            data_ready              =   1'b0    ;
            crc_initialize          =   1'b0    ;
            is_in_transaction       =   1'b0    ;

        end

        IN_TRANSACTION : begin

            send_data_pid           =   1'b0    ;   
            send_data_packet        =   1'b0    ;
            send_crc_byte0_packet   =   1'b0    ;
            send_crc_byte1_packet   =   1'b0    ;
            send_ack_packet         =   1'b0    ;
            send_nack_packet        =   1'b0    ;
            send_stall_packet       =   1'b0    ;
            send_nyet_packet        =   1'b0    ;   
            tx_byte_valid           =   1'b0    ;    
            tx_byte_start           =   1'b0    ;      
            tx_byte_end             =   1'b0    ;
            data_request            =   1'b0    ;
            data_ready              =   1'b0    ;
            crc_initialize          =   1'b0    ;
            is_in_transaction       =   1'b0    ;


        end

        ISSUE_DATA_REQUEST : begin

            send_data_pid           =   1'b0    ;   
            send_data_packet        =   1'b0    ;
            send_crc_byte0_packet   =   1'b0    ;
            send_crc_byte1_packet   =   1'b0    ;
            send_ack_packet         =   1'b0    ;
            send_nack_packet        =   1'b0    ;
            send_stall_packet       =   1'b0    ;
            send_nyet_packet        =   1'b0    ;   
            tx_byte_valid           =   1'b0    ;    
            tx_byte_start           =   1'b0    ;      
            tx_byte_end             =   1'b0    ;
            data_request            =   1'b1    ;
            data_ready              =   1'b0    ;
            crc_initialize          =   1'b0    ;
            is_in_transaction       =   1'b0    ;

        end

        ISSUE_DATA_READY : begin

            send_data_pid           =   1'b1    ;   
            send_data_packet        =   1'b0    ;
            send_crc_byte0_packet   =   1'b0    ;
            send_crc_byte1_packet   =   1'b0    ;
            send_ack_packet         =   1'b0    ;
            send_nack_packet        =   1'b0    ;
            send_stall_packet       =   1'b0    ;
            send_nyet_packet        =   1'b0    ;   
            tx_byte_valid           =   1'b1    ;    
            tx_byte_start           =   1'b1    ;      
            tx_byte_end             =   1'b0    ;
            data_request            =   1'b0    ;
            data_ready              =   1'b1    ;
            crc_initialize          =   1'b1    ;
            is_in_transaction       =   1'b0    ;

        end

        TRANSMITT_DATA : begin

            send_data_pid           =   1'b0    ;   
            send_data_packet        =   1'b1    ;
            send_crc_byte0_packet   =   1'b0    ;
            send_crc_byte1_packet   =   1'b0    ;
            send_ack_packet         =   1'b0    ;
            send_nack_packet        =   1'b0    ;
            send_stall_packet       =   1'b0    ;
            send_nyet_packet        =   1'b0    ;   
            tx_byte_valid           =   1'b1    ;    
            tx_byte_start           =   1'b0    ;      
            tx_byte_end             =   1'b0    ;
            data_request            =   1'b0    ;
            data_ready              =   1'b1    ;
            crc_initialize          =   1'b0    ;
            is_in_transaction       =   1'b0    ;

        end


        STALL : begin

            send_data_pid           =   1'b0    ;   
            send_data_packet        =   1'b0    ;
            send_crc_byte0_packet   =   1'b0    ;
            send_crc_byte1_packet   =   1'b0    ;
            send_ack_packet         =   1'b0    ;
            send_nack_packet        =   1'b0    ;
            send_stall_packet       =   1'b1    ;
            send_nyet_packet        =   1'b0    ;   
            tx_byte_valid           =   1'b1    ;    
            tx_byte_start           =   1'b1    ;      
            tx_byte_end             =   1'b1    ;
            data_request            =   1'b0    ;
            data_ready              =   1'b0    ;
            crc_initialize          =   1'b0    ;
            is_in_transaction       =   1'b0    ;

        end

        NACK : begin

            send_data_pid           =   1'b0    ;   
            send_data_packet        =   1'b0    ;
            send_crc_byte0_packet   =   1'b0    ;
            send_crc_byte1_packet   =   1'b0    ;
            send_ack_packet         =   1'b0    ;
            send_nack_packet        =   1'b1    ;
            send_stall_packet       =   1'b0    ;
            send_nyet_packet        =   1'b0    ;   
            tx_byte_valid           =   1'b1    ;    
            tx_byte_start           =   1'b1    ;      
            tx_byte_end             =   1'b1    ;
            data_request            =   1'b0    ;
            data_ready              =   1'b0    ;
            crc_initialize          =   1'b0    ;
            is_in_transaction       =   1'b0    ;

        end


        ACK : begin

            send_data_pid           =   1'b0    ;   
            send_data_packet        =   1'b0    ;
            send_crc_byte0_packet   =   1'b0    ;
            send_crc_byte1_packet   =   1'b0    ;
            send_ack_packet         =   1'b1    ;
            send_nack_packet        =   1'b0    ;
            send_stall_packet       =   1'b0    ;
            send_nyet_packet        =   1'b0    ;   
            tx_byte_valid           =   1'b1    ;    
            tx_byte_start           =   1'b1    ;      
            tx_byte_end             =   1'b1    ;
            data_request            =   1'b0    ;
            data_ready              =   1'b0    ;
            crc_initialize          =   1'b0    ;
            is_in_transaction       =   1'b0    ;

        end


        SEND_CRC_LSB : begin

            send_data_pid           =   1'b0    ;   
            send_data_packet        =   1'b0    ;
            send_crc_byte0_packet   =   1'b1    ;
            send_crc_byte1_packet   =   1'b0    ;
            send_ack_packet         =   1'b0    ;
            send_nack_packet        =   1'b0    ;
            send_stall_packet       =   1'b0    ;
            send_nyet_packet        =   1'b0    ;   
            tx_byte_valid           =   1'b1    ;    
            tx_byte_start           =   1'b0    ;      
            tx_byte_end             =   1'b0    ;
            data_request            =   1'b0    ;
            data_ready              =   1'b0    ;
            crc_initialize          =   1'b0    ;
            is_in_transaction       =   1'b0    ;

        end

        SEND_CRC_MSB : begin

            send_data_pid           =   1'b0    ;   
            send_data_packet        =   1'b0    ;
            send_crc_byte0_packet   =   1'b0    ;
            send_crc_byte1_packet   =   1'b1    ;
            send_ack_packet         =   1'b0    ;
            send_nack_packet        =   1'b0    ;
            send_stall_packet       =   1'b0    ;
            send_nyet_packet        =   1'b0    ;   
            tx_byte_valid           =   1'b1    ;    
            tx_byte_start           =   1'b0    ;      
            tx_byte_end             =   1'b1    ;
            data_request            =   1'b0    ;
            data_ready              =   1'b0    ;
            crc_initialize          =   1'b0    ;
            is_in_transaction       =   1'b1    ;

        end

        OUT_TRANSACTION : begin

            send_data_pid           =   1'b0    ;   
            send_data_packet        =   1'b0    ;
            send_crc_byte0_packet   =   1'b0    ;
            send_crc_byte1_packet   =   1'b0    ;
            send_ack_packet         =   1'b0    ;
            send_nack_packet        =   1'b0    ;
            send_stall_packet       =   1'b0    ;
            send_nyet_packet        =   1'b0    ;   
            tx_byte_valid           =   1'b0    ;    
            tx_byte_start           =   1'b0    ;      
            tx_byte_end             =   1'b0    ;
            data_request            =   1'b0    ;
            data_ready              =   1'b0    ;
            crc_initialize          =   1'b0    ;
            is_in_transaction       =   1'b0    ;

        end

        NYET : begin

            send_data_pid           =   1'b0    ;   
            send_data_packet        =   1'b0    ;
            send_crc_byte0_packet   =   1'b0    ;
            send_crc_byte1_packet   =   1'b0    ;
            send_ack_packet         =   1'b0    ;
            send_nack_packet        =   1'b0    ;
            send_stall_packet       =   1'b0    ;
            send_nyet_packet        =   1'b1    ;   
            tx_byte_valid           =   1'b1    ;    
            tx_byte_start           =   1'b1    ;      
            tx_byte_end             =   1'b1    ;
            data_request            =   1'b0    ;
            data_ready              =   1'b0    ;
            crc_initialize          =   1'b0    ;
            is_in_transaction       =   1'b0    ;

        end

        SET_UP : begin

            send_data_pid           =   1'b0    ;   
            send_data_packet        =   1'b0    ;
            send_crc_byte0_packet   =   1'b0    ;
            send_crc_byte1_packet   =   1'b0    ;
            send_ack_packet         =   1'b0    ;
            send_nack_packet        =   1'b0    ;
            send_stall_packet       =   1'b0    ;
            send_nyet_packet        =   1'b0    ;   
            tx_byte_valid           =   1'b0    ;    
            tx_byte_start           =   1'b0    ;      
            tx_byte_end             =   1'b0    ;
            data_request            =   1'b0    ;
            data_ready              =   1'b0    ;
            crc_initialize          =   1'b0    ;
            is_in_transaction       =   1'b0    ;

        end

        PING : begin

            send_data_pid           =   1'b0    ;   
            send_data_packet        =   1'b0    ;
            send_crc_byte0_packet   =   1'b0    ;
            send_crc_byte1_packet   =   1'b0    ;
            send_ack_packet         =   1'b0    ;
            send_nack_packet        =   1'b0    ;
            send_stall_packet       =   1'b0    ;
            send_nyet_packet        =   1'b0    ;   
            tx_byte_valid           =   1'b0    ;    
            tx_byte_start           =   1'b0    ;      
            tx_byte_end             =   1'b0    ;
            data_request            =   1'b0    ;
            data_ready              =   1'b0    ;
            crc_initialize          =   1'b0    ;
            is_in_transaction       =   1'b0    ;

        end

        default : begin

            send_data_pid           =   1'b0    ;   
            send_data_packet        =   1'b0    ;
            send_crc_byte0_packet   =   1'b0    ;
            send_crc_byte1_packet   =   1'b0    ;
            send_ack_packet         =   1'b0    ;
            send_nack_packet        =   1'b0    ;
            send_stall_packet       =   1'b0    ;
            send_nyet_packet        =   1'b0    ;   
            tx_byte_valid           =   1'b0    ;    
            tx_byte_start           =   1'b0    ;      
            tx_byte_end             =   1'b0    ;
            data_request            =   1'b0    ;
            data_ready              =   1'b0    ;
            crc_initialize          =   1'b0    ;
            is_in_transaction       =   1'b0    ;

        end

    endcase

end



endmodule






