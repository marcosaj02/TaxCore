CLASS zcl_txo_fiscal_setup DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.

  PRIVATE SECTION.
    DATA mo_out TYPE REF TO if_oo_adt_classrun_out.
    DATA mv_new TYPE i.
    DATA mv_skip TYPE i.
    METHODS add
      IMPORTING iv_list TYPE string iv_code TYPE string iv_desc TYPE string.
ENDCLASS.


CLASS zcl_txo_fiscal_setup IMPLEMENTATION.

  METHOD add.
    DATA lv_list TYPE c LENGTH 30.
    DATA lv_code TYPE c LENGTH 30.
    lv_list = iv_list.
    lv_code = iv_code.
    SELECT COUNT( * ) FROM ztxo_codelist WHERE list_name = @lv_list AND code = @lv_code INTO @DATA(lv_n).
    IF lv_n > 0.
      mv_skip = mv_skip + 1.
      RETURN.
    ENDIF.
    MODIFY ENTITIES OF zr_txo_codelist ENTITY CodeList
      CREATE FIELDS ( ListName Code Description )
      WITH VALUE #( ( %cid = 'C1' %is_draft = if_abap_behv=>mk-off ListName = iv_list Code = iv_code Description = iv_desc ) )
      MAPPED DATA(m) FAILED DATA(f) REPORTED DATA(r).
    COMMIT ENTITIES RESPONSE OF zr_txo_codelist FAILED DATA(cf) REPORTED DATA(cr).
    IF cf-codelist IS NOT INITIAL OR f-codelist IS NOT INITIAL.
      DATA(lv_msg) = ``.
      LOOP AT cr-codelist INTO DATA(ls_c) WHERE %msg IS BOUND.
        lv_msg = lv_msg && ls_c-%msg->if_message~get_text( ) && | |.
      ENDLOOP.
      ROLLBACK ENTITIES.
      mo_out->write( |  FALHOU { iv_list } { iv_code }: { lv_msg }| ).
    ELSE.
      mv_new = mv_new + 1.
    ENDIF.
  ENDMETHOD.

  METHOD if_oo_adt_classrun~main.
    mo_out = out.

    " 1) Funcoes do responsavel (Fiscal, item 1)
    add( iv_list = `SIGNAT_ROLE` iv_code = `SADM` iv_desc = `Sócio-administrador` ).
    add( iv_list = `SIGNAT_ROLE` iv_code = `ADMI` iv_desc = `Administrador` ).
    add( iv_list = `SIGNAT_ROLE` iv_code = `TITU` iv_desc = `Titular / empresário individual` ).
    add( iv_list = `SIGNAT_ROLE` iv_code = `DIRE` iv_desc = `Diretor` ).
    add( iv_list = `SIGNAT_ROLE` iv_code = `PRES` iv_desc = `Presidente` ).
    add( iv_list = `SIGNAT_ROLE` iv_code = `LIQU` iv_desc = `Liquidante` ).
    add( iv_list = `SIGNAT_ROLE` iv_code = `INVE` iv_desc = `Inventariante` ).

    " 2) Tipos de endereco (item 2)
    add( iv_list = `ADDR_TYPE` iv_code = `EN` iv_desc = `Entrega` ).
    add( iv_list = `ADDR_TYPE` iv_code = `CR` iv_desc = `Correspondência` ).
    add( iv_list = `ADDR_TYPE` iv_code = `RE` iv_desc = `Retirada` ).

    " 3) CRT da NF-e (campo próprio)
    add( iv_list = `CRT` iv_code = `1` iv_desc = `Simples Nacional` ).
    add( iv_list = `CRT` iv_code = `2` iv_desc = `Simples Nacional - excesso de sublimite` ).
    add( iv_list = `CRT` iv_code = `3` iv_desc = `Regime Normal` ).
    add( iv_list = `CRT` iv_code = `4` iv_desc = `MEI` ).

    " 14) Perfil da Raiz: lista controlada, perfil inicial PROP
    add( iv_list = `PROFILE_TYPE` iv_code = `PROP` iv_desc = `Entidade própria` ).

    " 8) Parametros criticos (ALLOW_IE_EXEMPT passa a ser critico) e suspensao do expurgo
    add( iv_list = `PARAM_CRITICAL` iv_code = `ALLOW_IE_EXEMPT` iv_desc = `Parâmetro crítico: só vale depois de aprovado` ).
    add( iv_list = `PARAM_CODE` iv_code = `PURGE_HOLD` iv_desc = `Suspender expurgo (booleano, global)` ).
    add( iv_list = `PARAM_CRITICAL` iv_code = `PURGE_HOLD` iv_desc = `Parâmetro crítico: só vale depois de aprovado` ).

    " 4) Formato da IE por UF (sem mascara; expressao regular)
    DATA(lt_ie) = VALUE string_table(
      ( `AC|^[0-9]{13}$` ) ( `AL|^[0-9]{9}$` )  ( `AP|^[0-9]{9}$` )  ( `AM|^[0-9]{9}$` )
      ( `BA|^[0-9]{8,9}$` ) ( `CE|^[0-9]{9}$` ) ( `DF|^[0-9]{13}$` ) ( `ES|^[0-9]{9}$` )
      ( `GO|^[0-9]{9}$` )  ( `MA|^[0-9]{9}$` )  ( `MT|^[0-9]{11}$` ) ( `MS|^[0-9]{9}$` )
      ( `MG|^[0-9]{13}$` ) ( `PA|^[0-9]{9}$` )  ( `PB|^[0-9]{9}$` )  ( `PR|^[0-9]{10}$` )
      ( `PE|^[0-9]{9}$` )  ( `PI|^[0-9]{9}$` )  ( `RJ|^[0-9]{8}$` )  ( `RN|^[0-9]{9,10}$` )
      ( `RS|^[0-9]{10}$` ) ( `RO|^[0-9]{14}$` ) ( `RR|^[0-9]{9}$` )  ( `SC|^[0-9]{9}$` )
      ( `SP|^([0-9]{12}\|P[0-9]{12})$` ) ( `SE|^[0-9]{9}$` ) ( `TO|^[0-9]{9}$` ) ).
    LOOP AT lt_ie INTO DATA(lv_row).
      SPLIT lv_row AT '|' INTO DATA(lv_uf) DATA(lv_rx).
      lv_rx = replace( val = lv_rx sub = `\|` with = `|` occ = 0 ).
      add( iv_list = `IE_FORMAT` iv_code = lv_uf iv_desc = lv_rx ).
    ENDLOOP.

    out->write( |Criados: { mv_new }; ja existiam: { mv_skip }| ).

    " 3) Descricao do regime 05 conforme o Fiscal
    SELECT SINGLE cl_uuid FROM ztxo_codelist WHERE list_name = 'TAX_REGIME' AND code = '05' INTO @DATA(lv_u).
    IF sy-subrc = 0.
      MODIFY ENTITIES OF zr_txo_codelist ENTITY CodeList
        UPDATE FIELDS ( Description )
        WITH VALUE #( ( ClUuid = lv_u %is_draft = if_abap_behv=>mk-off Description = `MEI — optante pelo SIMEI` ) )
        FAILED DATA(fu) REPORTED DATA(ru).
      COMMIT ENTITIES.
    ENDIF.
    SELECT COUNT( * ) FROM ztxo_codelist WHERE list_name = 'IE_FORMAT' INTO @DATA(lv_nf).
    out->write( |Linhas de IE_FORMAT agora: { lv_nf } (esperado 27)| ).
  ENDMETHOD.

ENDCLASS.

