CLASS zcl_txo_purge DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_apj_dt_exec_object.
    INTERFACES if_apj_rt_exec_object.
    INTERFACES if_oo_adt_classrun.

    " ADR-07 da ET: o arquivo original da carga é guardado por 90 dias; o payload dos itens
    " e a resposta do push, por 180 dias. A trilha de auditoria NÃO é expurgada.
    CONSTANTS gc_days_file    TYPE i VALUE 90.
    CONSTANTS gc_days_payload TYPE i VALUE 180.

    TYPES: BEGIN OF ty_result,
             files    TYPE i,
             payloads TYPE i,
             push_log TYPE i,
           END OF ty_result.

    " iv_dry = X só conta; vazio apaga de verdade.
    CLASS-METHODS run
      IMPORTING iv_dry           TYPE abap_boolean DEFAULT abap_true
      RETURNING VALUE(rs_result) TYPE ty_result.
ENDCLASS.


CLASS zcl_txo_purge IMPLEMENTATION.

  METHOD run.
    DATA lv_now TYPE timestampl.

    GET TIME STAMP FIELD lv_now.
    DATA(lv_cut_file)    = cl_abap_tstmp=>subtractsecs( tstmp = lv_now secs = gc_days_file * 86400 ).
    DATA(lv_cut_payload) = cl_abap_tstmp=>subtractsecs( tstmp = lv_now secs = gc_days_payload * 86400 ).
    DATA(lv_cut_ut) = utclong_add( val = utclong_current( ) days = 0 - gc_days_payload ).

    " 1) Arquivo original da carga (LOB do job): mais de 90 dias
    SELECT COUNT( * ) FROM ztxo_upljob
      WHERE created_at < @lv_cut_file
      INTO @rs_result-files.
    " 2) Payload dos itens: mais de 180 dias (pelo job de origem)
    SELECT COUNT( * ) FROM ztxo_uplitem AS i
      INNER JOIN ztxo_upljob AS j ON i~job_uuid = j~job_uuid
      WHERE j~created_at < @lv_cut_payload
      INTO @rs_result-payloads.
    " 3) Resposta do push (log de idempotência): mais de 180 dias
    SELECT COUNT( * ) FROM ztxo_inglog WHERE received_at < @lv_cut_ut INTO @rs_result-push_log.

    " Fiscal, item 17: o expurgo é suspenso enquanto o parâmetro global PURGE_HOLD estiver ativo (TRUE e aprovado).
    DATA lv_none TYPE d.
    DATA(lv_today) = cl_abap_context_info=>get_system_date( ).
    SELECT COUNT( * ) FROM ztxo_param
      WHERE scope_type = 'GLOBAL' AND param_code = 'PURGE_HOLD' AND param_value = 'TRUE' AND status = 'A'
        AND valid_from <= @lv_today AND ( valid_to = @lv_none OR valid_to >= @lv_today )
      INTO @DATA(lv_hold).
    IF lv_hold > 0 AND iv_dry = abap_false.
      RETURN.
    ENDIF.

    IF iv_dry = abap_true.
      RETURN.
    ENDIF.

    UPDATE ztxo_upljob SET file_content = @( VALUE xstring( ) )
      WHERE created_at < @lv_cut_file.
    UPDATE ztxo_uplitem SET payload_json = @( `` )
      WHERE job_uuid IN ( SELECT job_uuid FROM ztxo_upljob WHERE created_at < @lv_cut_payload )
        .
    DELETE FROM ztxo_inglog WHERE received_at < @lv_cut_ut.
  ENDMETHOD.


  METHOD if_apj_dt_exec_object~get_parameters.
    et_parameter_def = VALUE #( ( selname        = 'P_DRY'
                                  kind           = if_apj_dt_exec_object=>parameter
                                  datatype       = 'C'
                                  length         = 1
                                  param_text     = 'Somente simular (nao apaga)'
                                  checkbox_ind   = abap_true
                                  changeable_ind = abap_true ) ).
    et_parameter_val = VALUE #( ( selname = 'P_DRY' kind = if_apj_dt_exec_object=>parameter
                                  sign = 'I' option = 'EQ' low = '' ) ).
  ENDMETHOD.


  METHOD if_apj_rt_exec_object~execute.
    DATA(lv_dry) = abap_false.
    LOOP AT it_parameters INTO DATA(ls_par) WHERE selname = 'P_DRY'.
      lv_dry = xsdbool( ls_par-low = 'X' ).
    ENDLOOP.
    run( lv_dry ).
  ENDMETHOD.


  METHOD if_oo_adt_classrun~main.
    " Execução manual no console: SOMENTE SIMULA (conta o que seria expurgado).
    DATA(ls_res) = run( abap_true ).
    out->write( |Simulacao do expurgo: arquivos de carga com mais de { gc_days_file } dias: { ls_res-files }| ).
    out->write( |  payloads de itens com mais de { gc_days_payload } dias: { ls_res-payloads }| ).
    out->write( |  log do push com mais de { gc_days_payload } dias: { ls_res-push_log }| ).
    out->write( |Para apagar de verdade, agende o Application Job com o parametro P_DRY vazio.| ).
  ENDMETHOD.

ENDCLASS.

