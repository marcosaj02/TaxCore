CLASS zcl_txo_appr_lvl DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    " Fiscal, item 19: a ativação de Raiz e de CNPJ tem dois níveis de aprovação:
    " 1) gestor fiscal (ação "Aprovar nível 1"), 2) Contabilidade/Controladoria (ação "Aprovar").
    " Quem solicitou não aprova nenhum nível, e o nível 2 é outra pessoa que o nível 1.
    " O nível 1 fica registrado no payload da solicitação (campo l1_by).
    CONSTANTS gc_actvt_level1 TYPE c LENGTH 2 VALUE '43'.
    CONSTANTS gc_actvt_level2 TYPE c LENGTH 2 VALUE '75'.

    CLASS-METHODS level1_by
      IMPORTING iv_payload   TYPE string
      RETURNING VALUE(rv_by) TYPE string.

    " Registra o nível 1 da solicitação de ativação pendente do objeto. Texto vazio = ok.
    CLASS-METHODS record_level1
      IMPORTING iv_object_type TYPE clike
                iv_object_uuid TYPE sysuuid_x16
                iv_root        TYPE clike OPTIONAL
      RETURNING VALUE(rv_text) TYPE string.

    " Verificações do nível 2 (final) para a ativação. Texto vazio = pode decidir.
    CLASS-METHODS level2_problem
      IMPORTING iv_payload      TYPE string
                iv_requested_by TYPE clike
                iv_root         TYPE clike OPTIONAL
      RETURNING VALUE(rv_text)  TYPE string.
ENDCLASS.


CLASS zcl_txo_appr_lvl IMPLEMENTATION.

  METHOD level1_by.
    DATA(lv_key) = `"l1_by":"`.
    DATA(lv_pos) = find( val = iv_payload sub = lv_key ).
    IF lv_pos < 0.
      RETURN.
    ENDIF.
    DATA(lv_start) = lv_pos + strlen( lv_key ).
    DATA(lv_end) = find( val = iv_payload sub = `"` off = lv_start ).
    IF lv_end > lv_start.
      rv_by = substring( val = iv_payload off = lv_start len = lv_end - lv_start ).
    ENDIF.
  ENDMETHOD.


  METHOD record_level1.
    SELECT appr_uuid, requested_by, payload_json
      FROM ztxo_approval
      WHERE object_type = @( to_upper( CONV string( iv_object_type ) ) )
        AND object_uuid = @iv_object_uuid
        AND change_type = 'ACTIVATE'
        AND status      = 'P'
      ORDER BY requested_at DESCENDING
      INTO @DATA(ls_ap) UP TO 1 ROWS.
    ENDSELECT.
    IF sy-subrc <> 0.
      rv_text = `Sem solicitação de ativação pendente.`.
      RETURN.
    ENDIF.
    IF level1_by( ls_ap-payload_json ) IS NOT INITIAL.
      rv_text = `O nível 1 já foi aprovado.`.
      RETURN.
    ENDIF.
    IF ls_ap-requested_by = sy-uname.
      rv_text = `Quem solicitou não pode decidir (SoD).`.
      RETURN.
    ENDIF.
    IF zcl_txo_auth=>check_org( iv_actvt = gc_actvt_level1 iv_root = iv_root ) = abap_false.
      rv_text = `Sem autorização para aprovar o nível 1.`.
      RETURN.
    ENDIF.

    DATA(lv_json) = condense( ls_ap-payload_json ).
    DATA(lv_len) = strlen( lv_json ).
    IF lv_len < 2 OR substring( val = lv_json off = lv_len - 1 len = 1 ) <> `}`.
      lv_json = `{"from_status":"N","to_status":"A"}`.
      lv_len = strlen( lv_json ).
    ENDIF.
    DATA(lv_new) = substring( val = lv_json off = 0 len = lv_len - 1 ) && `,"l1_by":"` && sy-uname && `"}`.

    MODIFY ENTITIES OF zr_txo_approval
      ENTITY Approval
        UPDATE FIELDS ( PayloadJson )
        WITH VALUE #( ( ApprUuid = ls_ap-appr_uuid PayloadJson = lv_new ) )
      FAILED DATA(ls_f) REPORTED DATA(ls_r).
    IF ls_f-approval IS NOT INITIAL.
      rv_text = `Falha ao registrar o nível 1.`.
    ENDIF.
  ENDMETHOD.


  METHOD level2_problem.
    DATA(lv_l1) = level1_by( iv_payload ).
    IF lv_l1 IS INITIAL.
      rv_text = `Falta a aprovação do nível 1 (gestor fiscal).`.
    ELSEIF lv_l1 = sy-uname.
      rv_text = `O nível 2 deve ser outra pessoa que o nível 1.`.
    ELSEIF iv_requested_by = sy-uname.
      rv_text = `Quem solicitou não pode decidir (SoD).`.
    ELSEIF zcl_txo_auth=>check_org( iv_actvt = gc_actvt_level2 iv_root = iv_root ) = abap_false.
      rv_text = `Sem autorização para aprovar o nível 2.`.
    ENDIF.
  ENDMETHOD.

ENDCLASS.

