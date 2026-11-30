"! @testing ZCL_TXO_CPF
"! @testing ZCL_TXO_APPR_LVL
"! @testing ZCL_TXO_LOAD_UTIL
"! @testing ZCL_TXO_IBGE
CLASS zcl_txo_rules_ut2 DEFINITION
  PUBLIC
  FINAL
  FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    " --- CPF ---
    METHODS cpf_mask_sem_mascara        FOR TESTING.
    METHODS cpf_mask_com_mascara        FOR TESTING.
    METHODS cpf_mask_curto              FOR TESTING.
    METHODS cpf_normalize_remove_mascara FOR TESTING.
    METHODS cpf_normalize_remove_espacos FOR TESTING.
    METHODS cpf_valido_sem_mascara      FOR TESTING.
    METHODS cpf_valido_com_mascara      FOR TESTING.
    METHODS cpf_valido_outro            FOR TESTING.
    METHODS cpf_todos_iguais_invalido   FOR TESTING.
    METHODS cpf_digito_errado_invalido  FOR TESTING.
    METHODS cpf_curto_invalido          FOR TESTING.
    METHODS cpf_letras_invalido         FOR TESTING.

    " --- aprovacao em dois niveis ---
    METHODS nivel1_registrado           FOR TESTING.
    METHODS nivel1_ausente              FOR TESTING.
    METHODS nivel1_payload_vazio        FOR TESTING.

    " --- mascaramento de dados pessoais ---
    METHODS mascara_tres_campos         FOR TESTING.
    METHODS mascara_sem_dado_pessoal    FOR TESTING.
    METHODS mascara_com_espaco          FOR TESTING.

    " --- codigo IBGE da UF ---
    METHODS uf_code_27_ufs              FOR TESTING.
    METHODS uf_code_minuscula           FOR TESTING.
    METHODS uf_code_inexistente         FOR TESTING.
    METHODS uf_code_vazia               FOR TESTING.
    METHODS municipio_prefixo_de_cada_uf FOR TESTING.
ENDCLASS.


CLASS zcl_txo_rules_ut2 IMPLEMENTATION.

  METHOD cpf_mask_sem_mascara.
    cl_abap_unit_assert=>assert_equals( act = zcl_txo_cpf=>mask( `11144477735` ) exp = `***.444.777-**` ).
  ENDMETHOD.

  METHOD cpf_mask_com_mascara.
    cl_abap_unit_assert=>assert_equals( act = zcl_txo_cpf=>mask( `111.444.777-35` ) exp = `***.444.777-**` ).
  ENDMETHOD.

  METHOD cpf_mask_curto.
    cl_abap_unit_assert=>assert_equals( act = zcl_txo_cpf=>mask( `123` ) exp = `***.***.***-**` ).
  ENDMETHOD.

  METHOD cpf_normalize_remove_mascara.
    cl_abap_unit_assert=>assert_equals( act = zcl_txo_cpf=>normalize( `111.444.777-35` ) exp = `11144477735` ).
  ENDMETHOD.

  METHOD cpf_normalize_remove_espacos.
    cl_abap_unit_assert=>assert_equals( act = zcl_txo_cpf=>normalize( ` 111 444 ` ) exp = `111444` ).
  ENDMETHOD.

  METHOD cpf_valido_sem_mascara.
    cl_abap_unit_assert=>assert_true( zcl_txo_cpf=>is_valid( `11144477735` ) ).
  ENDMETHOD.

  METHOD cpf_valido_com_mascara.
    cl_abap_unit_assert=>assert_true( zcl_txo_cpf=>is_valid( `111.444.777-35` ) ).
  ENDMETHOD.

  METHOD cpf_valido_outro.
    cl_abap_unit_assert=>assert_true( zcl_txo_cpf=>is_valid( `52998224725` ) ).
  ENDMETHOD.

  METHOD cpf_todos_iguais_invalido.
    cl_abap_unit_assert=>assert_false( zcl_txo_cpf=>is_valid( `11111111111` ) ).
  ENDMETHOD.

  METHOD cpf_digito_errado_invalido.
    cl_abap_unit_assert=>assert_false( zcl_txo_cpf=>is_valid( `11144477734` ) ).
  ENDMETHOD.

  METHOD cpf_curto_invalido.
    cl_abap_unit_assert=>assert_false( zcl_txo_cpf=>is_valid( `123` ) ).
  ENDMETHOD.

  METHOD cpf_letras_invalido.
    cl_abap_unit_assert=>assert_false( zcl_txo_cpf=>is_valid( `abcdefghijk` ) ).
  ENDMETHOD.

  METHOD nivel1_registrado.
    cl_abap_unit_assert=>assert_equals(
      act = zcl_txo_appr_lvl=>level1_by( `{"from_status":"N","to_status":"A","l1_by":"ABC123"}` )
      exp = `ABC123` ).
  ENDMETHOD.

  METHOD nivel1_ausente.
    cl_abap_unit_assert=>assert_initial(
      zcl_txo_appr_lvl=>level1_by( `{"from_status":"N","to_status":"A"}` ) ).
  ENDMETHOD.

  METHOD nivel1_payload_vazio.
    cl_abap_unit_assert=>assert_initial( zcl_txo_appr_lvl=>level1_by( `` ) ).
  ENDMETHOD.

  METHOD mascara_tres_campos.
    cl_abap_unit_assert=>assert_equals(
      act = zcl_txo_load_util=>mask_personal( `{"cpf":"1","nome":"Ana","email":"a@b.c","phone":"9"}` )
      exp = `{"cpf":"***","nome":"Ana","email":"***","phone":"***"}` ).
  ENDMETHOD.

  METHOD mascara_sem_dado_pessoal.
    cl_abap_unit_assert=>assert_equals(
      act = zcl_txo_load_util=>mask_personal( `{"nome":"Ana"}` )
      exp = `{"nome":"Ana"}` ).
  ENDMETHOD.

  METHOD mascara_com_espaco.
    cl_abap_unit_assert=>assert_equals(
      act = zcl_txo_load_util=>mask_personal( `{"cpf" : "99999999999"}` )
      exp = `{"cpf" : "***"}` ).
  ENDMETHOD.

  METHOD uf_code_27_ufs.
    TYPES: BEGIN OF ty_uf,
             uf   TYPE string,
             code TYPE string,
           END OF ty_uf.
    DATA lt_exp TYPE STANDARD TABLE OF ty_uf WITH EMPTY KEY.
    lt_exp = VALUE #(
      ( uf = `RO` code = `11` ) ( uf = `AC` code = `12` ) ( uf = `AM` code = `13` ) ( uf = `RR` code = `14` )
      ( uf = `PA` code = `15` ) ( uf = `AP` code = `16` ) ( uf = `TO` code = `17` ) ( uf = `MA` code = `21` )
      ( uf = `PI` code = `22` ) ( uf = `CE` code = `23` ) ( uf = `RN` code = `24` ) ( uf = `PB` code = `25` )
      ( uf = `PE` code = `26` ) ( uf = `AL` code = `27` ) ( uf = `SE` code = `28` ) ( uf = `BA` code = `29` )
      ( uf = `MG` code = `31` ) ( uf = `ES` code = `32` ) ( uf = `RJ` code = `33` ) ( uf = `SP` code = `35` )
      ( uf = `PR` code = `41` ) ( uf = `SC` code = `42` ) ( uf = `RS` code = `43` ) ( uf = `MS` code = `50` )
      ( uf = `MT` code = `51` ) ( uf = `GO` code = `52` ) ( uf = `DF` code = `53` ) ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_exp ) exp = 27 ).
    LOOP AT lt_exp INTO DATA(ls_exp).
      cl_abap_unit_assert=>assert_equals( act = zcl_txo_ibge=>uf_code( ls_exp-uf ) exp = ls_exp-code
                                          msg = |UF { ls_exp-uf }| ).
    ENDLOOP.
  ENDMETHOD.

  METHOD uf_code_minuscula.
    cl_abap_unit_assert=>assert_equals( act = zcl_txo_ibge=>uf_code( `sp` ) exp = `35` ).
  ENDMETHOD.

  METHOD uf_code_inexistente.
    cl_abap_unit_assert=>assert_initial( zcl_txo_ibge=>uf_code( `XX` ) ).
  ENDMETHOD.

  METHOD uf_code_vazia.
    cl_abap_unit_assert=>assert_initial( zcl_txo_ibge=>uf_code( `` ) ).
  ENDMETHOD.

  METHOD municipio_prefixo_de_cada_uf.
    " Um município de outra UF é sempre recusado, mesmo sem a lista IBGE carregada.
    cl_abap_unit_assert=>assert_equals(
      act = zcl_txo_ibge=>problem( iv_uf = `AM` iv_code = `3550308` )
      exp = `Município não pertence à UF.` ).
    cl_abap_unit_assert=>assert_equals(
      act = zcl_txo_ibge=>problem( iv_uf = `RJ` iv_code = `3550308` )
      exp = `Município não pertence à UF.` ).
  ENDMETHOD.

ENDCLASS.

