"! @testing ZCL_TXO_VALIDITY
CLASS zcl_txo_validity_test DEFINITION
  PUBLIC
  FINAL
  FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    METHODS end_of_vazio            FOR TESTING.
    METHODS end_of_preenchido       FOR TESTING.
    METHODS intervalo_aberto_valido FOR TESTING.
    METHODS intervalo_invertido     FOR TESTING.
    METHODS intervalo_sem_inicio    FOR TESTING.
    METHODS sobrepoe_parcial        FOR TESTING.
    METHODS sobrepoe_contido        FOR TESTING.
    METHODS nao_sobrepoe_adjacente  FOR TESTING.
    METHODS sobrepoe_mesma_data     FOR TESTING.
    METHODS sobrepoe_vigencia_aberta FOR TESTING.
    METHODS nao_sobrepoe_antes_aberta FOR TESTING.
    METHODS dentro_do_pai           FOR TESTING.
    METHODS fora_inicio_antes_pai   FOR TESTING.
    METHODS fora_fim_depois_pai     FOR TESTING.
    METHODS fora_filho_aberto       FOR TESTING.
    METHODS pai_aberto_aceita_filho FOR TESTING.
ENDCLASS.



CLASS ZCL_TXO_VALIDITY_TEST IMPLEMENTATION.


  METHOD end_of_vazio.
    cl_abap_unit_assert=>assert_equals( act = zcl_txo_validity=>end_of( '00000000' ) exp = '99991231' ).
  ENDMETHOD.


  METHOD end_of_preenchido.
    cl_abap_unit_assert=>assert_equals( act = zcl_txo_validity=>end_of( '20261231' ) exp = '20261231' ).
  ENDMETHOD.


  METHOD intervalo_aberto_valido.
    cl_abap_unit_assert=>assert_true(
      act = zcl_txo_validity=>is_valid_range( iv_from = '20260101' iv_to = '00000000' ) ).
  ENDMETHOD.


  METHOD intervalo_invertido.
    cl_abap_unit_assert=>assert_false(
      act = zcl_txo_validity=>is_valid_range( iv_from = '20261231' iv_to = '20260101' ) ).
  ENDMETHOD.


  METHOD intervalo_sem_inicio.
    cl_abap_unit_assert=>assert_false(
      act = zcl_txo_validity=>is_valid_range( iv_from = '00000000' iv_to = '20261231' ) ).
  ENDMETHOD.


  METHOD sobrepoe_parcial.
    cl_abap_unit_assert=>assert_true(
      act = zcl_txo_validity=>overlaps( iv_from1 = '20260101' iv_to1 = '20260630'
                                        iv_from2 = '20260601' iv_to2 = '20261231' ) ).
  ENDMETHOD.


  METHOD sobrepoe_contido.
    cl_abap_unit_assert=>assert_true(
      act = zcl_txo_validity=>overlaps( iv_from1 = '20260101' iv_to1 = '20261231'
                                        iv_from2 = '20260301' iv_to2 = '20260331' ) ).
  ENDMETHOD.


  METHOD nao_sobrepoe_adjacente.
    " 31.12.2026 e 01.01.2027 são dias consecutivos, sem dia em comum
    cl_abap_unit_assert=>assert_false(
      act = zcl_txo_validity=>overlaps( iv_from1 = '20260101' iv_to1 = '20261231'
                                        iv_from2 = '20270101' iv_to2 = '20271231' ) ).
  ENDMETHOD.


  METHOD sobrepoe_mesma_data.
    " O fim de um é o início do outro: o dia 31.12.2026 pertence aos dois
    cl_abap_unit_assert=>assert_true(
      act = zcl_txo_validity=>overlaps( iv_from1 = '20260101' iv_to1 = '20261231'
                                        iv_from2 = '20261231' iv_to2 = '20271231' ) ).
  ENDMETHOD.


  METHOD sobrepoe_vigencia_aberta.
    cl_abap_unit_assert=>assert_true(
      act = zcl_txo_validity=>overlaps( iv_from1 = '20260101' iv_to1 = '00000000'
                                        iv_from2 = '20300101' iv_to2 = '20301231' ) ).
  ENDMETHOD.


  METHOD nao_sobrepoe_antes_aberta.
    cl_abap_unit_assert=>assert_false(
      act = zcl_txo_validity=>overlaps( iv_from1 = '20260101' iv_to1 = '00000000'
                                        iv_from2 = '20240101' iv_to2 = '20241231' ) ).
  ENDMETHOD.


  METHOD dentro_do_pai.
    cl_abap_unit_assert=>assert_true(
      act = zcl_txo_validity=>is_inside( iv_from = '20260301' iv_to = '20261130'
                                         iv_pfrom = '20260101' iv_pto = '20261231' ) ).
  ENDMETHOD.


  METHOD fora_inicio_antes_pai.
    cl_abap_unit_assert=>assert_false(
      act = zcl_txo_validity=>is_inside( iv_from = '20251201' iv_to = '20261130'
                                         iv_pfrom = '20260101' iv_pto = '20261231' ) ).
  ENDMETHOD.


  METHOD fora_fim_depois_pai.
    cl_abap_unit_assert=>assert_false(
      act = zcl_txo_validity=>is_inside( iv_from = '20260301' iv_to = '20270131'
                                         iv_pfrom = '20260101' iv_pto = '20261231' ) ).
  ENDMETHOD.


  METHOD fora_filho_aberto.
    " Filho sem fim (aberto) não cabe em um pai que termina em 31.12.2026
    cl_abap_unit_assert=>assert_false(
      act = zcl_txo_validity=>is_inside( iv_from = '20260301' iv_to = '00000000'
                                         iv_pfrom = '20260101' iv_pto = '20261231' ) ).
  ENDMETHOD.


  METHOD pai_aberto_aceita_filho.
    cl_abap_unit_assert=>assert_true(
      act = zcl_txo_validity=>is_inside( iv_from = '20260301' iv_to = '20300101'
                                         iv_pfrom = '20260101' iv_pto = '00000000' ) ).
  ENDMETHOD.
ENDCLASS.
