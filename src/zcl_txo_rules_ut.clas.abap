"! @testing ZCL_TXO_IBGE
CLASS zcl_txo_rules_ut DEFINITION
  PUBLIC
  FINAL
  FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    METHODS uf_code_sp            FOR TESTING.
    METHODS uf_code_inexistente   FOR TESTING.
    METHODS municipio_da_uf_ok    FOR TESTING.
    METHODS municipio_de_outra_uf FOR TESTING.
    METHODS municipio_vazio_ok    FOR TESTING.
    METHODS ie_sem_lista_ok       FOR TESTING.
    METHODS json_lista_de_objetos FOR TESTING.
    METHODS json_envelope         FOR TESTING.
    METHODS json_sem_registros    FOR TESTING.
    METHODS mascara_dados_pessoais FOR TESTING.
ENDCLASS.


CLASS zcl_txo_rules_ut IMPLEMENTATION.

  METHOD uf_code_sp.
    cl_abap_unit_assert=>assert_equals( act = zcl_txo_ibge=>uf_code( `SP` ) exp = `35` ).
    cl_abap_unit_assert=>assert_equals( act = zcl_txo_ibge=>uf_code( `rj` ) exp = `33` ).
  ENDMETHOD.

  METHOD uf_code_inexistente.
    cl_abap_unit_assert=>assert_initial( zcl_txo_ibge=>uf_code( `XX` ) ).
  ENDMETHOD.

  METHOD municipio_da_uf_ok.
    " 3550308 = São Paulo (SP). Sem a lista IBGE_MUN carregada só confere o prefixo;
    " com a lista completa carregada, o município existe nela.
    cl_abap_unit_assert=>assert_initial( zcl_txo_ibge=>problem( iv_uf = `SP` iv_code = `3550308` ) ).
  ENDMETHOD.

  METHOD municipio_de_outra_uf.
    " 3304557 = Rio de Janeiro (RJ), informado numa UF SP
    cl_abap_unit_assert=>assert_equals(
      act = zcl_txo_ibge=>problem( iv_uf = `SP` iv_code = `3304557` )
      exp = `Município não pertence à UF.` ).
  ENDMETHOD.

  METHOD municipio_vazio_ok.
    cl_abap_unit_assert=>assert_initial( zcl_txo_ibge=>problem( iv_uf = `SP` iv_code = `` ) ).
  ENDMETHOD.

  METHOD ie_sem_lista_ok.
    " UF sem linha na lista IE_FORMAT: não há conferência de formato
    cl_abap_unit_assert=>assert_initial( zcl_txo_ibge=>ie_problem( iv_uf = `ZZ` iv_reg = `qualquer coisa` ) ).
  ENDMETHOD.

  METHOD json_lista_de_objetos.
    DATA(lv_xml) = cl_abap_conv_codepage=>create_out( codepage = 'UTF-8' )->convert(
      source = `[{"a":"1","b":"x"},{"a":"2","b":"y"}]` ).
    zcl_txo_load_parser=>parse( EXPORTING iv_content = lv_xml iv_file_type = `JSON`
                                IMPORTING et_headers = DATA(lt_h) et_rows = DATA(lt_r) ev_error = DATA(lv_err) ).
    cl_abap_unit_assert=>assert_initial( lv_err ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_h ) exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_r ) exp = 2 ).
  ENDMETHOD.

  METHOD json_envelope.
    DATA(lv_xml) = cl_abap_conv_codepage=>create_out( codepage = 'UTF-8' )->convert(
      source = `{"entityType":"COMP","records":[{"company_code":"A001","valid_to":null}]}` ).
    zcl_txo_load_parser=>parse( EXPORTING iv_content = lv_xml iv_file_type = `JSON`
                                IMPORTING et_headers = DATA(lt_h) et_rows = DATA(lt_r) ev_error = DATA(lv_err) ).
    cl_abap_unit_assert=>assert_initial( lv_err ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_r ) exp = 1 ).
  ENDMETHOD.

  METHOD json_sem_registros.
    DATA(lv_xml) = cl_abap_conv_codepage=>create_out( codepage = 'UTF-8' )->convert( source = `{"records":[]}` ).
    zcl_txo_load_parser=>parse( EXPORTING iv_content = lv_xml iv_file_type = `JSON`
                                IMPORTING et_headers = DATA(lt_h) et_rows = DATA(lt_r) ev_error = DATA(lv_err) ).
    cl_abap_unit_assert=>assert_not_initial( lv_err ).
  ENDMETHOD.

  METHOD mascara_dados_pessoais.
    DATA(lv_out) = zcl_txo_load_util=>mask_personal(
      `{"cpf":"11144477735","person_name":"Ana","email":"a@b.com","phone":"11999990000"}` ).
    cl_abap_unit_assert=>assert_equals(
      act = lv_out
      exp = `{"cpf":"***","person_name":"Ana","email":"***","phone":"***"}` ).
  ENDMETHOD.

ENDCLASS.

