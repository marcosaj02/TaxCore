CLASS zcl_txo_audit DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    " Origem da alteração gravada na trilha: UI (tela), LOAD (carga em massa), PUSH (integração).
    " A carga em massa e o push ajustam este valor antes de efetivar.
    CLASS-DATA gv_source TYPE c LENGTH 10 VALUE 'UI'.

    " Grava a trilha (ORG-VAL-050) para as linhas de um save_modified: CREATE, UPDATE ou DELETE.
    " Só INSERT: não há UPDATE nem DELETE na trilha. Não faz COMMIT (usa o do RAP).
    " CPF, e-mail e telefone NUNCA são gravados (LGPD): entram como ***.
    CLASS-METHODS log_rows
      IMPORTING iv_type      TYPE clike
                iv_key_field TYPE clike
                iv_action    TYPE clike
                it_rows      TYPE ANY TABLE.

  PRIVATE SECTION.
    CLASS-METHODS row_json
      IMPORTING is_row          TYPE any
                iv_only_changed TYPE abap_boolean
      RETURNING VALUE(rv_json)  TYPE string.
ENDCLASS.


CLASS zcl_txo_audit IMPLEMENTATION.

  METHOD row_json.
    DATA lv_json TYPE string.
    FIELD-SYMBOLS <ls_ctl> TYPE any.
    FIELD-SYMBOLS <lv_flag> TYPE any.
    FIELD-SYMBOLS <lv_val> TYPE any.

    DATA(lo_t) = CAST cl_abap_structdescr( cl_abap_typedescr=>describe_by_data( is_row ) ).
    DATA(lv_has_ctl) = abap_false.
    ASSIGN COMPONENT '%CONTROL' OF STRUCTURE is_row TO <ls_ctl>.
    IF sy-subrc = 0.
      lv_has_ctl = abap_true.
    ENDIF.

    LOOP AT lo_t->get_included_view( ) INTO DATA(ls_c).
      IF substring( val = ls_c-name off = 0 len = 1 ) = '%' OR ls_c-type->kind <> cl_abap_typedescr=>kind_elem.
        CONTINUE.
      ENDIF.
      IF iv_only_changed = abap_true.
        IF lv_has_ctl = abap_false.
          CONTINUE.
        ENDIF.
        ASSIGN COMPONENT ls_c-name OF STRUCTURE <ls_ctl> TO <lv_flag>.
        IF sy-subrc <> 0 OR <lv_flag> <> if_abap_behv=>mk-on.
          CONTINUE.
        ENDIF.
      ENDIF.
      ASSIGN COMPONENT ls_c-name OF STRUCTURE is_row TO <lv_val>.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.

      IF lv_json CS |"{ ls_c-name }":|.
        CONTINUE.
      ENDIF.
      DATA(lv_txt) = |{ <lv_val> }|.
      IF ls_c-name = 'CPF' OR ls_c-name = 'EMAIL' OR ls_c-name = 'PHONE'.
        lv_txt = `***`.
      ENDIF.
      lv_txt = replace( val = lv_txt sub = `\` with = `\\` occ = 0 ).
      lv_txt = replace( val = lv_txt sub = `"` with = `\"` occ = 0 ).
      IF lv_json IS NOT INITIAL.
        lv_json = lv_json && `,`.
      ENDIF.
      lv_json = lv_json && |"{ ls_c-name }":"{ lv_txt }"|.
    ENDLOOP.

    rv_json = |\{{ lv_json }\}|.
  ENDMETHOD.


  METHOD log_rows.
    FIELD-SYMBOLS <lv_key> TYPE any.
    DATA ls_audit TYPE ztxo_audit.
    DATA lv_corr  TYPE c LENGTH 36.

    TRY.
        lv_corr = cl_system_uuid=>create_uuid_c36_static( ).
      CATCH cx_uuid_error.
        CLEAR lv_corr.
    ENDTRY.

    LOOP AT it_rows ASSIGNING FIELD-SYMBOL(<ls_row>).
      ASSIGN COMPONENT iv_key_field OF STRUCTURE <ls_row> TO <lv_key>.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.

      CLEAR ls_audit.
      TRY.
          ls_audit-audit_uuid = cl_system_uuid=>create_uuid_x16_static( ).
        CATCH cx_uuid_error.
          CONTINUE.
      ENDTRY.

      ls_audit-client         = sy-mandt.
      ls_audit-object_type    = iv_type.
      ls_audit-object_uuid    = <lv_key>.
      ls_audit-action         = iv_action.
      ls_audit-actor          = sy-uname.
      ls_audit-changed_at     = utclong_current( ).
      ls_audit-correlation_id = lv_corr.
      ls_audit-source         = gv_source.
      IF iv_action <> 'DELETE'.
        ls_audit-new_json = row_json( is_row = <ls_row> iv_only_changed = xsdbool( iv_action = 'UPDATE' ) ).
      ENDIF.

      INSERT ztxo_audit FROM @ls_audit.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.

