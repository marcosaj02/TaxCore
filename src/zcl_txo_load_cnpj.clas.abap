CLASS zcl_txo_load_cnpj DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zif_txo_load_entity.

  PRIVATE SECTION.
    " Estrutura do JSON da linha (nomes iguais às colunas do modelo)
    TYPES: BEGIN OF ty_payload,
             cnpj              TYPE string,
             legal_name        TYPE string,
             trade_name        TYPE string,
             uf                TYPE string,
             municipality_code TYPE string,
             cnae_main         TYPE string,
             legal_nature      TYPE string,
             tax_regime        TYPE string,
              crt               TYPE string,
             fiscal_email      TYPE string,
             valid_from        TYPE string,
             valid_to          TYPE string,
           END OF ty_payload.

    CONSTANTS gc_ufs TYPE string VALUE `AC AL AP AM BA CE DF ES GO MA MT MS MG PA PB PR PE PI RJ RN RS RO RR SC SP SE TO`.

    CLASS-METHODS in_codelist
      IMPORTING iv_list       TYPE string
                iv_code       TYPE string
      RETURNING VALUE(rv_ok)  TYPE abap_boolean.
ENDCLASS.



CLASS ZCL_TXO_LOAD_CNPJ IMPLEMENTATION.


  METHOD zif_txo_load_entity~get_entity_type.
    rv_type = 'CNPJ'.
  ENDMETHOD.


  METHOD zif_txo_load_entity~get_columns.
    " Obrigatórias conforme o BO atual: CNPJ e início de vigência.
    " root_cnpj é opcional: a raiz é derivada do prefixo do CNPJ; se vier, é conferida.
    rt_cols = VALUE #(
      ( name = 'root_cnpj'          required = abap_false )
      ( name = 'cnpj'               required = abap_true )
      ( name = 'legal_name'         required = abap_false )
      ( name = 'trade_name'         required = abap_false )
      ( name = 'uf'                 required = abap_false )
      ( name = 'municipality_code'  required = abap_false )
      ( name = 'cnae_main'          required = abap_false )
      ( name = 'legal_nature'       required = abap_false )
      ( name = 'tax_regime'         required = abap_false )
       ( name = 'crt'                required = abap_false )
      ( name = 'fiscal_email'       required = abap_false )
      ( name = 'valid_from'         required = abap_true )
      ( name = 'valid_to'           required = abap_false )
      ( name = 'action'             required = abap_false ) ).
  ENDMETHOD.


  METHOD in_codelist.
    DATA lv_code30 TYPE c LENGTH 30.
    DATA lv_list30 TYPE c LENGTH 30.
    lv_code30 = iv_code.
    lv_list30 = iv_list.
    SELECT SINGLE @abap_true
      FROM ztxo_codelist
      WHERE list_name = @lv_list30
        AND code      = @lv_code30
        AND is_active = 'X'
      INTO @rv_ok.
    IF sy-subrc <> 0.
      rv_ok = abap_false.
    ENDIF.
  ENDMETHOD.


  METHOD zif_txo_load_entity~create_rows.
    " Grava por EML no MESMO BO da tela (ZR_TXO_CNPJ): normalização, raiz, ordem,
    " matriz e as validações de CNPJ, vínculo e vigência rodam como na tela.
    DATA lt_create TYPE TABLE FOR CREATE zr_txo_cnpj.
    DATA ls_p      TYPE ty_payload.
    DATA lv_from   TYPE d.
    DATA lv_to     TYPE d.
    DATA lv_state  TYPE c LENGTH 1.
    DATA ls_out    TYPE zif_txo_load_entity=>ty_commit_out.

    LOOP AT it_rows INTO DATA(ls_in).
      CLEAR ls_p.
      xco_cp_json=>data->from_string( ls_in-payload_json )->write_to( REF #( ls_p ) ).
      zcl_txo_load_util=>parse_date( EXPORTING iv_text = ls_p-valid_from IMPORTING ev_date = lv_from ev_state = lv_state ).
      zcl_txo_load_util=>parse_date( EXPORTING iv_text = ls_p-valid_to   IMPORTING ev_date = lv_to   ev_state = lv_state ).
      APPEND VALUE #( %cid             = |ROW{ ls_in-row_no }|
                      %is_draft        = if_abap_behv=>mk-off
                      Cnpj             = ls_p-cnpj
                      LegalName        = ls_p-legal_name
                      TradeName        = ls_p-trade_name
                      Uf               = ls_p-uf
                      MunicipalityCode = ls_p-municipality_code
                      CnaeMain         = ls_p-cnae_main
                      LegalNature      = ls_p-legal_nature
                      TaxRegime        = ls_p-tax_regime
                       Crt              = ls_p-crt
                      FiscalEmail      = ls_p-fiscal_email
                      ValidFrom        = lv_from
                      ValidTo          = lv_to ) TO lt_create.
    ENDLOOP.

    CHECK lt_create IS NOT INITIAL.

    MODIFY ENTITIES OF zr_txo_cnpj
      ENTITY Cnpj
        CREATE FIELDS ( Cnpj LegalName TradeName Uf MunicipalityCode CnaeMain
                        LegalNature TaxRegime Crt FiscalEmail ValidFrom ValidTo )
        WITH lt_create
      MAPPED   DATA(ls_mapped)
      FAILED   DATA(ls_failed)
      REPORTED DATA(ls_reported).

    LOOP AT it_rows INTO ls_in.
      DATA(lv_cid) = |ROW{ ls_in-row_no }|.
      CLEAR ls_out.
      ls_out-row_no = ls_in-row_no.
      ASSIGN ls_mapped-cnpj[ KEY cid %cid = lv_cid ] TO FIELD-SYMBOL(<ls_map>).
      IF sy-subrc = 0 AND NOT line_exists( ls_failed-cnpj[ KEY cid %cid = lv_cid ] ).
        ls_out-ok          = abap_true.
        ls_out-target_uuid = <ls_map>-CnpjUuid.
      ELSE.
        ls_out-text = zcl_txo_load_util=>reason( is_reported = ls_reported iv_cid = lv_cid iv_default = `Falha ao criar o CNPJ (regra do BO).` ).
      ENDIF.
      APPEND ls_out TO rt_out.
    ENDLOOP.
  ENDMETHOD.


  METHOD zif_txo_load_entity~validate_row.
    DATA lt_err    TYPE string_table.
    DATA lt_warn   TYPE string_table.
    DATA lv_from   TYPE d.
    DATA lv_to     TYPE d.
    DATA lv_st_f   TYPE c LENGTH 1.
    DATA lv_st_t   TYPE c LENGTH 1.
    DATA lv_cnpj14 TYPE c LENGTH 14.
    DATA lv_prefix TYPE c LENGTH 8.
    DATA lv_init   TYPE d.
    DATA lv_cnt    TYPE i.

    DATA(lv_cnpj)     = zcl_txo_cnpj=>normalize( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'cnpj' ) ).
    DATA(lv_root_col) = zcl_txo_cnpj=>normalize( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'root_cnpj' ) ).
    DATA(lv_legal)    = zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'legal_name' ).
    DATA(lv_trade)    = zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'trade_name' ).
    DATA(lv_uf)       = to_upper( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'uf' ) ).
    DATA(lv_mun)      = zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'municipality_code' ).
    DATA(lv_cnae)     = zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'cnae_main' ).
    DATA(lv_nature)   = zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'legal_nature' ).
    DATA(lv_regime)   = zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'tax_regime' ).
    DATA(lv_crt)      = zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'crt' ).
    DATA(lv_email)    = zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'fiscal_email' ).
    DATA(lv_action)   = to_upper( zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'action' ) ).
    DATA(lv_txt_f)    = zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'valid_from' ).
    DATA(lv_txt_t)    = zcl_txo_load_util=>cell( it_cells = it_cells iv_col = 'valid_to' ).

    " CNPJ (ORG-VAL-005)
    IF lv_cnpj IS INITIAL.
      APPEND |cnpj é obrigatório.| TO lt_err.
    ELSEIF zcl_txo_cnpj=>is_valid( lv_cnpj ) = abap_false.
      APPEND |CNPJ inválido (formato ou dígito).| TO lt_err.
    ENDIF.

    " Texto livre: tamanhos
    IF strlen( lv_legal ) > 160.
      APPEND |legal_name excede 160 caracteres.| TO lt_err.
    ENDIF.
    IF strlen( lv_trade ) > 160.
      APPEND |trade_name excede 160 caracteres.| TO lt_err.
    ENDIF.
    IF strlen( lv_mun ) > 7.
      APPEND |municipality_code excede 7 caracteres.| TO lt_err.
    ENDIF.
    IF strlen( lv_cnae ) > 7.
      APPEND |cnae_main excede 7 caracteres.| TO lt_err.
    ENDIF.
    IF strlen( lv_email ) > 241.
      APPEND |fiscal_email excede 241 caracteres.| TO lt_err.
    ENDIF.

    " UF
    IF lv_uf IS NOT INITIAL AND zcl_txo_region=>is_active_uf( lv_uf ) = abap_false.
      APPEND |uf inválida: { lv_uf }.| TO lt_err.
    ENDIF.

    " Listas técnicas (as mesmas dos match codes da tela)
    IF lv_nature IS NOT INITIAL AND in_codelist( iv_list = `LEGAL_NATURE` iv_code = lv_nature ) = abap_false.
      APPEND |legal_nature { lv_nature } fora da lista.| TO lt_err.
    ENDIF.
    IF lv_crt IS NOT INITIAL AND in_codelist( iv_list = `CRT` iv_code = lv_crt ) = abap_false.
      APPEND |crt { lv_crt } inválido: use 1, 2, 3 ou 4.| TO lt_err.
    ENDIF.
    IF lv_regime IS NOT INITIAL AND in_codelist( iv_list = `TAX_REGIME` iv_code = lv_regime ) = abap_false.
      APPEND |tax_regime { lv_regime } fora da lista.| TO lt_err.
    ENDIF.

    " E-mail: alerta, não bloqueia
    IF lv_email IS NOT INITIAL AND NOT contains( val = lv_email sub = `@` ).
      APPEND |fiscal_email sem @.| TO lt_warn.
    ENDIF.

    " A carga só cria registros
    IF lv_action IS NOT INITIAL AND lv_action <> 'CREATE'.
      APPEND |action: só CREATE é permitido.| TO lt_err.
    ENDIF.

    " Vigência
    zcl_txo_load_util=>parse_date( EXPORTING iv_text = lv_txt_f IMPORTING ev_date = lv_from ev_state = lv_st_f ).
    zcl_txo_load_util=>parse_date( EXPORTING iv_text = lv_txt_t IMPORTING ev_date = lv_to   ev_state = lv_st_t ).
    IF lv_st_f = 'E'.
      APPEND |valid_from é obrigatório.| TO lt_err.
    ELSEIF lv_st_f = 'X'.
      APPEND |valid_from: data inválida.| TO lt_err.
    ENDIF.
    IF lv_st_t = 'X'.
      APPEND |valid_to: data inválida.| TO lt_err.
    ENDIF.
    DATA(lv_range_ok) = abap_false.
    IF lv_st_f = 'O' AND lv_st_t <> 'X'.
      lv_range_ok = zcl_txo_validity=>is_valid_range( iv_from = lv_from iv_to = lv_to ).
      IF lv_range_ok = abap_false.
        APPEND |Vigência: início maior que o fim.| TO lt_err.
      ENDIF.
    ENDIF.

    " Regras de banco: só se CNPJ e vigência estão íntegros
    IF lt_err IS INITIAL.
      lv_cnpj14 = lv_cnpj.
      lv_prefix = zcl_txo_cnpj=>root_of( lv_cnpj ).

      " Coluna root_cnpj, se informada, deve ser o prefixo do CNPJ (ORG-VAL-007)
      IF lv_root_col IS NOT INITIAL AND lv_root_col <> lv_prefix.
        APPEND |root_cnpj diverge do prefixo do CNPJ.| TO lt_err.
      ENDIF.

      " Raiz existente e vigência dentro da raiz (ORG-VAL-006 e 020)
      SELECT root_uuid, valid_from, valid_to
        FROM ztxo_root
        WHERE root_cnpj = @lv_prefix
        ORDER BY valid_from DESCENDING
        INTO TABLE @DATA(lt_roots)
        UP TO 1 ROWS.
      IF lt_roots IS INITIAL.
        APPEND |Sem raiz cadastrada: { lv_prefix }.| TO lt_err.
      ELSEIF zcl_txo_validity=>is_inside( iv_from  = lv_from
                                          iv_to    = lv_to
                                          iv_pfrom = lt_roots[ 1 ]-valid_from
                                          iv_pto   = lt_roots[ 1 ]-valid_to ) = abap_false.
        IF zcl_txo_load_util=>gv_skip_validity = abap_false.
          APPEND |Vigência fora da vigência da raiz.| TO lt_err.
        ENDIF.
      ENDIF.

      " Já existe no destino? (ORG-VAL-008; a carga só cria)
      DATA(lv_to_eff) = zcl_txo_validity=>end_of( lv_to ).
      SELECT COUNT( * )
        FROM ztxo_cnpj
        WHERE cnpj       =  @lv_cnpj14
          AND status     IN ( 'N', 'V', 'A' )
          AND valid_from <= @lv_to_eff
          AND ( valid_to = @lv_init OR valid_to >= @lv_from )
        INTO @lv_cnt.
      IF lv_cnt > 0 AND zcl_txo_load_util=>gv_skip_validity = abap_false.
        APPEND |CNPJ já existe com vigência sobreposta.| TO lt_err.
      ENDIF.
    ENDIF.

    " Valores normalizados (o que será gravado no JSON da linha)
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'cnpj'              iv_val = lv_cnpj   CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'legal_name'        iv_val = lv_legal  CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'trade_name'        iv_val = lv_trade  CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'uf'                iv_val = lv_uf     CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'municipality_code' iv_val = lv_mun    CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'cnae_main'         iv_val = lv_cnae   CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'legal_nature'      iv_val = lv_nature CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'tax_regime'        iv_val = lv_regime CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'crt'               iv_val = lv_crt    CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'fiscal_email'      iv_val = lv_email  CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'valid_from'        iv_val = zcl_txo_load_util=>to_iso( lv_from ) CHANGING ct_cells = rs_result-cells ).
    zcl_txo_load_util=>add_cell( EXPORTING iv_col = 'valid_to'          iv_val = zcl_txo_load_util=>to_iso( lv_to )   CHANGING ct_cells = rs_result-cells ).

    rs_result-action        = 'CREATE'.
    rs_result-nat_key       = |{ lv_cnpj }\|{ zcl_txo_load_util=>to_iso( lv_from ) }|.
    rs_result-overlap_group = lv_cnpj.
    rs_result-valid_from    = lv_from.
    rs_result-valid_to      = lv_to.

    IF lt_err IS NOT INITIAL.
      rs_result-status = 'ER'.
      rs_result-text   = concat_lines_of( table = lt_err sep = | \| | ).
    ELSEIF lt_warn IS NOT INITIAL.
      rs_result-status = 'WN'.
      rs_result-text   = concat_lines_of( table = lt_warn sep = | \| | ).
    ELSE.
      rs_result-status = 'VA'.
    ENDIF.
  ENDMETHOD.
ENDCLASS.
