CLASS zcl_txo_load_validator DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    " Limite da carga síncrona (decisão do projeto)
    CONSTANTS gc_max_rows TYPE i VALUE 1000.

    TYPES: BEGIN OF ty_item,
             row_no       TYPE i,
             action       TYPE c LENGTH 8,
             status       TYPE c LENGTH 2,
             payload_json TYPE string,
             error_text   TYPE c LENGTH 255,
           END OF ty_item,
           ty_items TYPE STANDARD TABLE OF ty_item WITH EMPTY KEY.

    " Lê o arquivo e valida cada linha com o adaptador da entidade.
    " ev_error preenchido = o arquivo inteiro foi rejeitado (cabeçalho, limite, formato).
    " Status da linha: VA válida, WN alerta, ER erro, DF duplicada/sobreposta no arquivo.
    " Adaptador da entidade (ROOT, CNPJ); vazio se a entidade não tem adaptador.
    CLASS-METHODS adapter_for
      IMPORTING iv_entity_type    TYPE string
      RETURNING VALUE(ro_adapter) TYPE REF TO zif_txo_load_entity.

    CLASS-METHODS run
      IMPORTING iv_entity_type TYPE string
                iv_file_type   TYPE string
                iv_content     TYPE xstring
      EXPORTING et_items       TYPE ty_items
                ev_total       TYPE i
                ev_valid       TYPE i
                ev_errors      TYPE i
                ev_error       TYPE string
                ev_error_short TYPE string
                ev_validate_only TYPE abap_boolean.

  PRIVATE SECTION.
    TYPES: BEGIN OF ty_seen,
             row_no        TYPE i,
             nat_key       TYPE string,
             overlap_group TYPE string,
             valid_from    TYPE d,
             valid_to      TYPE d,
           END OF ty_seen.

    " Corta o texto em 50 caracteres (limite das mensagens do RAP nesta configuração)
    CLASS-METHODS short_text
      IMPORTING iv_text        TYPE string
      RETURNING VALUE(rv_text) TYPE string.

    CLASS-METHODS get_adapter
      IMPORTING iv_entity_type    TYPE string
      RETURNING VALUE(ro_adapter) TYPE REF TO zif_txo_load_entity.
ENDCLASS.



CLASS ZCL_TXO_LOAD_VALIDATOR IMPLEMENTATION.


  METHOD short_text.
    IF strlen( iv_text ) <= 50.
      rv_text = iv_text.
    ELSE.
      rv_text = substring( val = iv_text off = 0 len = 47 ) && `...`.
    ENDIF.
  ENDMETHOD.


  METHOD get_adapter.
    CASE to_upper( iv_entity_type ).
      WHEN 'ROOT'.
        ro_adapter = NEW zcl_txo_load_root( ).
      WHEN 'CNPJ'.
        ro_adapter = NEW zcl_txo_load_cnpj( ).
      WHEN 'IE'.
        ro_adapter = NEW zcl_txo_load_ie( ).
      WHEN 'IM'.
        ro_adapter = NEW zcl_txo_load_im( ).
      WHEN 'ADDR'.
        ro_adapter = NEW zcl_txo_load_addr( ).
      WHEN 'SIGNAT'.
        ro_adapter = NEW zcl_txo_load_signat( ).
      WHEN 'PARAM'.
        ro_adapter = NEW zcl_txo_load_param( ).
      WHEN 'COMP'.
        ro_adapter = NEW zcl_txo_load_comp( ).
      WHEN 'PLANT'.
        ro_adapter = NEW zcl_txo_load_plant( ).
      WHEN 'CCTR'.
        ro_adapter = NEW zcl_txo_load_cctr( ).
      WHEN 'GLAC'.
        ro_adapter = NEW zcl_txo_load_glac( ).
      WHEN 'ORGMAP'.
        ro_adapter = NEW zcl_txo_load_orgmap( ).
      WHEN 'ACCLINK'.
        ro_adapter = NEW zcl_txo_load_acclink( ).
      WHEN 'CODELIST'.
        ro_adapter = NEW zcl_txo_load_codelist( ).
    ENDCASE.
  ENDMETHOD.


  METHOD adapter_for.
    ro_adapter = get_adapter( iv_entity_type ).
  ENDMETHOD.


  METHOD run.
    CLEAR: et_items, ev_total, ev_valid, ev_errors, ev_error, ev_error_short, ev_validate_only.
    zcl_txo_load_util=>gv_skip_validity = abap_false.

    DATA(lo_adapter) = get_adapter( iv_entity_type ).
    IF lo_adapter IS NOT BOUND.
      ev_error       = |Entidade sem adaptador de carga: { iv_entity_type }.|.
      ev_error_short = short_text( ev_error ).
      RETURN.
    ENDIF.

    zcl_txo_load_parser=>parse( EXPORTING iv_content   = iv_content
                                          iv_file_type = iv_file_type
                                IMPORTING et_headers   = DATA(lt_headers)
                                          et_rows      = DATA(lt_rows)
                                          ev_error     = ev_error ).
    IF ev_error IS NOT INITIAL.
      ev_error_short = short_text( ev_error ).
      RETURN.
    ENDIF.

    " Primeira aba sem cabeçalho: o arquivo está vazio ou não pôde ser lido
    IF lt_headers IS INITIAL.
      ev_error       = |A primeira aba está vazia ou o cabeçalho não pôde ser lido.|.
      ev_error_short = |Primeira aba vazia ou ilegível.|.
      RETURN.
    ENDIF.

    " Colunas obrigatórias presentes no cabeçalho
    DATA lt_missing TYPE string_table.
    LOOP AT lo_adapter->get_columns( ) INTO DATA(ls_col) WHERE required = abap_true.
      IF NOT line_exists( lt_headers[ table_line = ls_col-name ] ).
        APPEND ls_col-name TO lt_missing.
      ENDIF.
    ENDLOOP.
    " Só falta valid_from: valida com a data de hoje (modo "somente validação").
    " O job NUNCA pode ser efetivado nesse modo (o handler o deixa em VE).
    DATA lv_validate_only TYPE abap_boolean.
    IF lines( lt_missing ) = 1 AND lt_missing[ 1 ] = `valid_from`.
      lv_validate_only = abap_true.
      CLEAR lt_missing.
      LOOP AT lt_rows ASSIGNING FIELD-SYMBOL(<ls_inj>).
        APPEND VALUE #( col = `valid_from`
                        val = zcl_txo_load_util=>to_iso( cl_abap_context_info=>get_system_date( ) ) )
          TO <ls_inj>-cells.
      ENDLOOP.
    ENDIF.

    IF lt_missing IS NOT INITIAL.
      ev_error       = |Coluna(s) obrigatória(s) ausente(s) no cabeçalho: { concat_lines_of( table = lt_missing sep = `, ` ) }.|.
      ev_error_short = short_text( |Faltam colunas: { concat_lines_of( table = lt_missing sep = `, ` ) }.| ).
      RETURN.
    ENDIF.

    IF lt_rows IS INITIAL.
      ev_error       = |Arquivo sem linhas de dados.|.
      ev_error_short = ev_error.
      RETURN.
    ENDIF.
    IF lines( lt_rows ) > gc_max_rows.
      ev_error       = |Arquivo com { lines( lt_rows ) } linhas; o limite da carga síncrona é { gc_max_rows }.|.
      ev_error_short = short_text( |Máximo de { gc_max_rows } linhas por carga (arquivo: { lines( lt_rows ) }).| ).
      RETURN.
    ENDIF.

    " Modo somente validação: não confere vigência (a data injetada é fictícia)
    zcl_txo_load_util=>gv_skip_validity = lv_validate_only.

    DATA lt_seen TYPE STANDARD TABLE OF ty_seen WITH EMPTY KEY.
    DATA ls_item TYPE ty_item.

    LOOP AT lt_rows INTO DATA(ls_row).
      DATA(ls_res) = lo_adapter->validate_row( ls_row-cells ).

      DATA(lv_status) = ls_res-status.
      DATA(lv_text)   = CONV string( ls_res-text ).

      " Duplicidade e sobreposição dentro do próprio arquivo
      IF lv_status <> 'ER'.
        LOOP AT lt_seen INTO DATA(ls_seen) WHERE overlap_group = ls_res-overlap_group.
          IF ls_seen-nat_key = ls_res-nat_key.
            lv_status = 'DF'.
            lv_text   = |Duplicada: mesma chave da linha { ls_seen-row_no }.|.
            EXIT.
          ELSEIF zcl_txo_validity=>overlaps( iv_from1 = ls_res-valid_from
                                             iv_to1   = ls_res-valid_to
                                             iv_from2 = ls_seen-valid_from
                                             iv_to2   = ls_seen-valid_to ) = abap_true.
            lv_status = 'DF'.
            lv_text   = |Vigência sobrepõe a da linha { ls_seen-row_no }.|.
            EXIT.
          ENDIF.
        ENDLOOP.
      ENDIF.

      IF lv_validate_only = abap_true AND lv_status = 'VA'.
        lv_status = 'WN'.
        lv_text   = |Vigência não conferida: arquivo sem valid_from.|.
      ENDIF.

      IF lv_status = 'VA' OR lv_status = 'WN'.
        APPEND VALUE #( row_no        = ls_row-row_no
                        nat_key       = ls_res-nat_key
                        overlap_group = ls_res-overlap_group
                        valid_from    = ls_res-valid_from
                        valid_to      = ls_res-valid_to ) TO lt_seen.
        ev_valid = ev_valid + 1.
      ELSE.
        ev_errors = ev_errors + 1.
      ENDIF.

      CLEAR ls_item.
      ls_item-row_no       = ls_row-row_no.
      ls_item-action       = ls_res-action.
      ls_item-status       = lv_status.
      ls_item-payload_json = zcl_txo_load_util=>to_json( ls_res-cells ).
      ls_item-error_text   = lv_text.
      APPEND ls_item TO et_items.
    ENDLOOP.

    ev_total = lines( et_items ).
    ev_validate_only = lv_validate_only.
    zcl_txo_load_util=>gv_skip_validity = abap_false.
  ENDMETHOD.
ENDCLASS.
