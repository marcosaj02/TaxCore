@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Ajuda de pesquisa - Regime tributário'
@Search.searchable: true
@ObjectModel.resultSet.sizeCategory: #XS
define view entity ZI_TXO_VH_REGIME
  as select from ztxo_codelist
{
      @ObjectModel.text.element: [ 'Description' ]
      @Search.defaultSearchElement: true
      @EndUserText.label: 'Regime tributário'
  key cast( code as abap.char( 2 ) ) as Code,

      @Search.defaultSearchElement: true
      @Semantics.text: true
      @EndUserText.label: 'Descrição'
      description                    as Description,

      @UI.hidden: true
      sort_no                        as SortNo
}
where
      list_name = 'TAX_REGIME'
  and is_active = 'X'
