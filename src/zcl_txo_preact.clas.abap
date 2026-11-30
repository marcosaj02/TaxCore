CLASS zcl_txo_preact DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    " ORG-VAL-019: estabelecimento só vai para ativação com endereço fiscal (FI) vigente
    " no início da vigência do CNPJ. Devolve o motivo do bloqueio (vazio = pode seguir).
    CLASS-METHODS cnpj
      IMPORTING iv_cnpj_uuid     TYPE sysuuid_x16
      RETURNING VALUE(rv_reason) TYPE string.
ENDCLASS.


CLASS zcl_txo_preact IMPLEMENTATION.

  METHOD cnpj.
    DATA lv_none TYPE d.
    SELECT SINGLE valid_from FROM ztxo_cnpj WHERE cnpj_uuid = @iv_cnpj_uuid INTO @DATA(lv_from).
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    SELECT COUNT( * ) FROM ztxo_addr
      WHERE cnpj_uuid = @iv_cnpj_uuid
        AND addr_type = 'FI'
        AND status    <> 'I' AND status <> 'S' AND status <> 'O' AND status <> 'R'
        AND valid_from <= @lv_from
        AND ( valid_to = @lv_none OR valid_to >= @lv_from )
      INTO @DATA(lv_n).
    IF lv_n = 0.
      rv_reason = `Informe o endereço fiscal (FI) vigente.`.
      RETURN.
    ENDIF.

    " Fiscal, item 1: responsável fiscal interno (RESP) e representação legal vigentes.
    SELECT COUNT( * ) FROM ztxo_signat
      WHERE cnpj_uuid = @iv_cnpj_uuid
        AND role_code = 'RESP'
        AND status    <> 'I' AND status <> 'S' AND status <> 'O' AND status <> 'R'
        AND valid_from <= @lv_from
        AND ( valid_to = @lv_none OR valid_to >= @lv_from )
      INTO @DATA(lv_resp).
    IF lv_resp = 0.
      rv_reason = `Informe o responsável fiscal (RESP) vigente.`.
      RETURN.
    ENDIF.

    SELECT COUNT( * ) FROM ztxo_signat
      WHERE cnpj_uuid = @iv_cnpj_uuid
        AND ( role_code = 'REPL' OR role_code = 'SADM' OR role_code = 'ADMI' OR role_code = 'TITU'
           OR role_code = 'DIRE' OR role_code = 'PRES' OR role_code = 'LIQU' OR role_code = 'INVE' )
        AND status    <> 'I' AND status <> 'S' AND status <> 'O' AND status <> 'R'
        AND valid_from <= @lv_from
        AND ( valid_to = @lv_none OR valid_to >= @lv_from )
      INTO @DATA(lv_leg).
    IF lv_leg = 0.
      rv_reason = `Informe a representação legal vigente.`.
    ENDIF.
  ENDMETHOD.

ENDCLASS.

