CLASS zcl_txo_load_util DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    " Quando verdadeiro, os adaptadores NÃO conferem vigência (raiz e sobreposição).
    " Usado só no modo "somente validação" (arquivo sem a coluna valid_from).
    CLASS-DATA gv_skip_validity TYPE abap_boolean.

    " Valor de uma coluna (sem espaços nas pontas); vazio se a coluna não existe.
    CLASS-METHODS cell
      IMPORTING it_cells      TYPE zif_txo_load_entity=>ty_cells
                iv_col        TYPE string
      RETURNING VALUE(rv_val) TYPE string.

    " Interpreta data em yyyy-MM-dd, dd/MM/yyyy ou número serial do Excel.
    " ev_state: E = vazio, O = ok, X = inválido
    CLASS-METHODS parse_date
      IMPORTING iv_text  TYPE string
      EXPORTING ev_date  TYPE d
                ev_state TYPE c.

    " Data em yyyy-MM-dd (vazio se a data for inicial)
    CLASS-METHODS to_iso
      IMPORTING iv_date       TYPE d
      RETURNING VALUE(rv_iso) TYPE string.

    " Objeto JSON simples {"coluna":"valor",...} com escape correto
    CLASS-METHODS to_json
      IMPORTING it_cells       TYPE zif_txo_load_entity=>ty_cells
      RETURNING VALUE(rv_json) TYPE string.

    " Motivo real da recusa do BO: mensagem (reported) da linha (%cid = ROW<n>) ou, na falta,
    " a primeira mensagem existente (ex.: CNPJ bloqueado por rascunho). Sem mensagem: o padrão.
    CLASS-METHODS reason
      IMPORTING is_reported    TYPE any
                iv_cid         TYPE clike
                iv_default     TYPE string
      RETURNING VALUE(rv_text) TYPE string.

    " LGPD: mascara CPF, e-mail e telefone no JSON da linha depois da efetivação.
    CLASS-METHODS mask_personal
      IMPORTING iv_json        TYPE string
      RETURNING VALUE(rv_json) TYPE string.

    CLASS-METHODS add_cell
      IMPORTING iv_col   TYPE string
                iv_val   TYPE string
      CHANGING  ct_cells TYPE zif_txo_load_entity=>ty_cells.
ENDCLASS.



CLASS ZCL_TXO_LOAD_UTIL IMPLEMENTATION.


  METHOD cell.
    READ TABLE it_cells INTO DATA(ls_cell) WITH KEY col = iv_col.
    IF sy-subrc = 0.
      rv_val = condense( ls_cell-val ).
    ENDIF.
  ENDMETHOD.


  METHOD parse_date.
    CLEAR ev_date.
    ev_state = 'X'.

    DATA(lv_text) = condense( iv_text ).
    IF lv_text IS INITIAL.
      ev_state = 'E'.
      RETURN.
    ENDIF.

    DATA lv_y      TYPE i.
    DATA lv_m      TYPE i.
    DATA lv_d      TYPE i.
    DATA lv_p      TYPE decfloat34.
    DATA lv_serial TYPE i.

    IF matches( val = lv_text pcre = `\d{4}-\d{2}-\d{2}.*` ).
      lv_y = CONV i( substring( val = lv_text off = 0 len = 4 ) ).
      lv_m = CONV i( substring( val = lv_text off = 5 len = 2 ) ).
      lv_d = CONV i( substring( val = lv_text off = 8 len = 2 ) ).

    ELSEIF matches( val = lv_text pcre = `\d{2}/\d{2}/\d{4}.*` ).
      lv_d = CONV i( substring( val = lv_text off = 0 len = 2 ) ).
      lv_m = CONV i( substring( val = lv_text off = 3 len = 2 ) ).
      lv_y = CONV i( substring( val = lv_text off = 6 len = 4 ) ).

    ELSEIF matches( val = lv_text pcre = `\d{5}(\.\d+)?` ).
      " Número serial do Excel: dias desde 30.12.1899
      lv_p      = lv_text.
      lv_serial = trunc( lv_p ).
      DATA(lv_base) = CONV d( '18991230' ).
      ev_date  = lv_base + lv_serial.
      ev_state = 'O'.
      RETURN.

    ELSE.
      RETURN.
    ENDIF.

    IF lv_y < 1900 OR lv_y > 9999 OR lv_m < 1 OR lv_m > 12 OR lv_d < 1.
      RETURN.
    ENDIF.

    DATA lv_dim TYPE i.
    CASE lv_m.
      WHEN 2.
        IF ( lv_y MOD 4 = 0 AND lv_y MOD 100 <> 0 ) OR lv_y MOD 400 = 0.
          lv_dim = 29.
        ELSE.
          lv_dim = 28.
        ENDIF.
      WHEN 4 OR 6 OR 9 OR 11.
        lv_dim = 30.
      WHEN OTHERS.
        lv_dim = 31.
    ENDCASE.
    IF lv_d > lv_dim.
      RETURN.
    ENDIF.

    ev_date = |{ lv_y ALIGN = RIGHT WIDTH = 4 PAD = '0' }{ lv_m ALIGN = RIGHT WIDTH = 2 PAD = '0' }{ lv_d ALIGN = RIGHT WIDTH = 2 PAD = '0' }|.
    ev_state = 'O'.
  ENDMETHOD.


  METHOD to_iso.
    IF iv_date IS INITIAL.
      RETURN.
    ENDIF.
    rv_iso = |{ iv_date DATE = ISO }|.
  ENDMETHOD.


  METHOD to_json.
    rv_json = `{`.
    LOOP AT it_cells INTO DATA(ls_cell).
      IF sy-tabix > 1.
        rv_json = rv_json && `,`.
      ENDIF.
      rv_json = rv_json && `"` && escape( val = ls_cell-col format = cl_abap_format=>e_json_string ) &&
                `":"` && escape( val = ls_cell-val format = cl_abap_format=>e_json_string ) && `"`.
    ENDLOOP.
    rv_json = rv_json && `}`.
  ENDMETHOD.


  METHOD reason.
    DATA lv_any TYPE string.
    DATA lo_msg TYPE REF TO if_abap_behv_message.
    FIELD-SYMBOLS <lt_tab> TYPE ANY TABLE.

    DATA(lo_t) = CAST cl_abap_structdescr( cl_abap_typedescr=>describe_by_data( is_reported ) ).
    LOOP AT lo_t->get_included_view( ) INTO DATA(ls_c).
      IF ls_c-type->kind <> cl_abap_typedescr=>kind_table.
        CONTINUE.
      ENDIF.
      ASSIGN COMPONENT ls_c-name OF STRUCTURE is_reported TO <lt_tab>.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      LOOP AT <lt_tab> ASSIGNING FIELD-SYMBOL(<ls_row>).
        ASSIGN COMPONENT '%MSG' OF STRUCTURE <ls_row> TO FIELD-SYMBOL(<lv_m>).
        IF sy-subrc <> 0.
          CONTINUE.
        ENDIF.
        CLEAR lo_msg.
        TRY.
            lo_msg ?= <lv_m>.
          CATCH cx_sy_move_cast_error.
            CONTINUE.
        ENDTRY.
        IF lo_msg IS NOT BOUND.
          CONTINUE.
        ENDIF.
        DATA(lv_txt) = lo_msg->if_message~get_text( ).
        ASSIGN COMPONENT '%CID' OF STRUCTURE <ls_row> TO FIELD-SYMBOL(<lv_cid>).
        IF sy-subrc = 0 AND <lv_cid> = iv_cid.
          rv_text = lv_txt.
          RETURN.
        ENDIF.
        IF lv_any IS INITIAL.
          lv_any = lv_txt.
        ENDIF.
      ENDLOOP.
    ENDLOOP.
    rv_text = COND #( WHEN lv_any IS NOT INITIAL THEN lv_any ELSE iv_default ).
  ENDMETHOD.


  METHOD mask_personal.
    rv_json = iv_json.
    DATA(lt_keys) = VALUE string_table( ( `cpf` ) ( `email` ) ( `phone` ) ).
    LOOP AT lt_keys INTO DATA(lv_key).
      rv_json = replace( val = rv_json
                         pcre = `("` && lv_key && `"\s*:\s*")[^"]*(")`
                         with = `$1***$2`
                         occ  = 0 ).
    ENDLOOP.
  ENDMETHOD.


  METHOD add_cell.
    APPEND VALUE #( col = iv_col val = iv_val ) TO ct_cells.
  ENDMETHOD.
ENDCLASS.
