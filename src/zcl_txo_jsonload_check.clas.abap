CLASS zcl_txo_jsonload_check DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
ENDCLASS.


CLASS zcl_txo_jsonload_check IMPLEMENTATION.

  METHOD if_oo_adt_classrun~main.
    DATA(lv_json) = `{"entityType":"COMP","records":[` &&
      `{"company_code":"Z801","company_name":"Empresa JSON","country":"BRA","currency":"BRL","chart_of_accounts":"CAB","valid_from":"2026-01-01"},` &&
      `{"company_code":"Z802","company_name":"Sem pa\u00eds","currency":"BRL","valid_from":"2026-01-01"},` &&
      `{"company_code":"Z803","company_name":"Acentua\u00e7\u00e3o \u00e9","country":"BRA","currency":"BRL","valid_from":"2026-01-01","valid_to":null}` &&
      `]}`.
    DATA(lv_xml) = cl_abap_conv_codepage=>create_out( codepage = 'UTF-8' )->convert( source = lv_json ).

    " 1) leitura direta pelo parser
    zcl_txo_load_parser=>parse( EXPORTING iv_content = lv_xml iv_file_type = `JSON`
                                IMPORTING et_headers = DATA(lt_h) et_rows = DATA(lt_r) ev_error = DATA(lv_err) ).
    out->write( |Parser: erro [{ lv_err }], colunas { lines( lt_h ) }, linhas { lines( lt_r ) } (esperado 3)| ).
    out->write( |  cabecalho: { concat_lines_of( table = lt_h sep = `,` ) }| ).
    LOOP AT lt_r INTO DATA(ls_r).
      DATA(lv_name) = ``.
      LOOP AT ls_r-cells INTO DATA(ls_c) WHERE col = 'company_name'.
        lv_name = ls_c-val.
      ENDLOOP.
      out->write( |  linha { ls_r-row_no }: company_name = { lv_name }| ).
    ENDLOOP.

    " 2) pelo job (validacao como na tela)
    DATA(lv_since) = utclong_add( val = utclong_current( ) minutes = -2 ).
    MODIFY ENTITIES OF zr_txo_upljob ENTITY Job
      CREATE FIELDS ( EntityType FileName FileContent )
      WITH VALUE #( ( %cid = 'J1' EntityType = `COMP` FileName = `teste_json.json` FileContent = lv_xml ) )
      MAPPED DATA(m) FAILED DATA(f) REPORTED DATA(r).
    COMMIT ENTITIES RESPONSE OF zr_txo_upljob FAILED DATA(cf) REPORTED DATA(cr).
    SELECT SINGLE job_uuid, file_type, status FROM ztxo_upljob WHERE file_name = 'teste_json.json' INTO @DATA(ls_job).
    out->write( |Job criado: tipo { ls_job-file_type }, status { ls_job-status }| ).

    MODIFY ENTITIES OF zr_txo_upljob ENTITY Job
      EXECUTE Validate FROM VALUE #( ( JobUuid = ls_job-job_uuid ) ) FAILED DATA(fv) REPORTED DATA(rv).
    COMMIT ENTITIES.
    SELECT SINGLE status FROM ztxo_upljob WHERE job_uuid = @ls_job-job_uuid INTO @DATA(lv_st).
    SELECT COUNT( * ) FROM ztxo_uplitem WHERE job_uuid = @ls_job-job_uuid INTO @DATA(lv_items).
    SELECT COUNT( * ) FROM ztxo_valissue WHERE source_uuid = @ls_job-job_uuid INTO @DATA(lv_iss).
    out->write( |Validado: status { lv_st } (VE = com erro), itens { lv_items }, pendencias { lv_iss } (esperado 1: Z802 sem pais)| ).
    SELECT message_text FROM ztxo_valissue WHERE source_uuid = @ls_job-job_uuid INTO TABLE @DATA(lt_msg).
    LOOP AT lt_msg INTO DATA(ls_m).
      out->write( |  { ls_m-message_text }| ).
    ENDLOOP.

    " limpeza
    MODIFY ENTITIES OF zr_txo_upljob ENTITY Job
      DELETE FROM VALUE #( ( JobUuid = ls_job-job_uuid ) ) FAILED DATA(fd) REPORTED DATA(rd).
    COMMIT ENTITIES.
    DELETE FROM ztxo_valissue WHERE source_uuid = @ls_job-job_uuid.
    DELETE FROM ztxo_audit WHERE changed_at >= @lv_since.
    SELECT COUNT( * ) FROM ztxo_upljob WHERE file_name = 'teste_json.json' INTO @DATA(lv_left).
    SELECT COUNT( * ) FROM ztxo_comp INTO @DATA(lv_comp).
    out->write( |Limpeza: jobs de teste restantes { lv_left } (esperado 0); empresas { lv_comp } (esperado 3)| ).
  ENDMETHOD.

ENDCLASS.

