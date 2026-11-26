module      tx_top_protocol     (

    input   logic           clk                         ,
    input   logic           rst_n                       ,
    input   logic           endpoint_stalled            ,
    input   logic           pid_valid                   ,
    input   logic   [3:0]   pid_in                      ,
    input   logic   [1:0]   speed                       ,
    input   logic   [1:0]   transaction_type            ,
    input   logic   [7:0]   payload_byte                ,
    input   logic           payload_byte_valid          ,
    input   logic           endpoint_nyet               ,
    input   logic           sync_error                  ,
    input   logic           stuff_error                 ,
    input   logic           pid_error                   ,
    input   logic           crc5_error                  ,
    input   logic           crc16_error                 ,

    input   logic           data_last                   ,
    input   logic           space_available             ,
    input   logic           data_available              ,
    input   logic           bt_timeout                  ,
    input   logic           in_ack_valid                ,
    input   logic   [1:0]   frame_transaction           ,
    input   logic   [3:0]   endpoint_address            ,
    input   logic           mf_start_indicator          ,

    output  logic   [7:0]   tx_byte                     ,
    output  logic           tx_byte_valid               ,
    output  logic           tx_byte_start               ,
    output  logic           tx_byte_end                 ,
    output  logic           payload_request             ,
    output  logic           payload_ready               

                            )                           ;


localparam  logic   [7:0]       ACK         =   8'hD2   ;
localparam  logic   [7:0]       NAK         =   8'h5A   ;
localparam  logic   [7:0]       STALL       =   8'h1E   ;
localparam  logic   [7:0]       NYET        =   8'h96   ;

localparam  logic   [3:0]       OUT         =   4'h1    ;
localparam  logic   [3:0]       IN          =   4'h9    ;
localparam  logic   [3:0]       PING        =   4'h4    ;
localparam  logic   [3:0]       SETUP       =   4'hD    ;




logic               is_in_pid               ;
logic               is_out_pid              ;
logic               is_ping_pid             ;
logic               is_setup_pid            ;
logic               is_in_transaction       ;

logic   [15:0]      crc16_out               ;
logic               crc_data_in_valid       ;
logic               crc_initialize          ;
logic   [7:0]       data_pid_byte           ;
logic               send_data_pid           ;
logic               send_data_packet        ;
logic               send_crc_byte0_packet   ;
logic               send_crc_byte1_packet   ;
logic               send_ack_packet         ;
logic               send_nack_packet        ;
logic               send_stall_packet       ;
logic               send_nyet_packet        ;



assign  is_in_pid           =   pid_in  ==  IN                          ;
assign  is_out_pid          =   pid_in  ==  OUT                         ;
assign  is_ping_pid         =   pid_in  ==  PING                        ;
assign  is_setup_pid        =   pid_in  ==  SETUP                       ;


assign  crc_data_in_valid   =   payload_byte_valid && payload_ready     ;



transmiting_controller    transmiting_controller_instance           (

            .clk                        (clk)                       ,
            .rst_n                      (rst_n)                     ,
            .endpoint_stalled           (endpoint_stalled)          ,
            .pid_valid                  (pid_valid)                 ,
            .is_pid_in_i                (is_in_pid)                 ,
            .is_pid_out_i               (is_out_pid)                ,
            .is_pid_setup               (is_setup_pid)              ,
            .is_pid_ping                (is_ping_pid)               ,
            .speed                      (speed)                     ,
            .transaction_type           (transaction_type)          ,
            .endpoint_nyet              (endpoint_nyet)             ,
            .sync_error                 (sync_error)                ,
            .stuff_error                (stuff_error)               ,
            .crc16_error                (crc16_error)               ,
            .crc5_error                 (crc5_error)                ,
            .pid_error                  (pid_error)                 ,
            .data_last                  (data_last)                 ,
            .space_available            (space_available)           ,
            .data_available             (data_available)            ,
            .data_valid                 (payload_byte_valid)        ,
            .bt_timeout                 (bt_timeout)                ,
            .send_data_pid              (send_data_pid)             ,
            .send_data_packet           (send_data_packet)          ,
            .send_crc_byte0_packet      (send_crc_byte0_packet)     ,
            .send_crc_byte1_packet      (send_crc_byte1_packet)     ,
            .send_ack_packet            (send_ack_packet)           ,
            .send_nack_packet           (send_nack_packet)          ,
            .send_stall_packet          (send_stall_packet)         ,
            .send_nyet_packet           (send_nyet_packet)          ,
            .tx_byte_valid              (tx_byte_valid)             ,
            .tx_byte_start              (tx_byte_start)             ,
            .tx_byte_end                (tx_byte_end)               ,
            .data_request               (payload_request)           ,
            .data_ready                 (payload_ready)             ,
            .crc_initialize             (crc_initialize)            ,
            .is_in_transaction          (is_in_transaction)         


                                        )                           ;



data_pid_generator_top          data_pid_generator_instance         (


            .clk                        (clk)                       ,
            .rst_n                      (rst_n)                     ,
            .speed                      (speed)                     ,
            .transfer_type              (transaction_type)          ,
            .frame_transaction          (frame_transaction)         ,
            .mf_start_indicator         (mf_start_indicator)        ,
            .is_in_transaction          (is_in_transaction)         ,
            .in_ack_valid               (in_ack_valid)              ,
            .endpoint_address           (endpoint_address)          ,
            .data_pid                   (data_pid_byte)             

                                        )                           ;

                                        

crc_16_gen      crc16_gen_instance      (

            .clk                        (clk)                       ,
            .rst_n                      (rst_n)                     ,
            .init                       (crc_initialize)            ,
            .data_valid                 (crc_data_in_valid)         ,
            .data_in                    (payload_byte)              ,
            .crc_out                    (crc16_out)  

                                        )                           ;


always_comb
begin

    case({send_data_pid,send_data_packet,send_crc_byte0_packet,send_crc_byte1_packet,send_ack_packet,send_nack_packet,send_stall_packet,send_nyet_packet})

        8'b1000_0000    :   tx_byte     =   data_pid_byte       ;
        8'b0100_0000    :   tx_byte     =   payload_byte        ;
        8'b0010_0000    :   tx_byte     =   crc16_out[7:0]      ;
        8'b0001_0000    :   tx_byte     =   crc16_out[15:8]     ;
        8'b0000_1000    :   tx_byte     =   ACK                 ;
        8'b0000_0100    :   tx_byte     =   NAK                 ;
        8'b0000_0010    :   tx_byte     =   STALL               ;
        8'b0000_0001    :   tx_byte     =   NYET                ;
        default         :   tx_byte     =   8'd0                ;

    endcase

end


endmodule
        


