@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Ajuda de pesquisa - Tipo de endereço'
@Search.searchable: true
@ObjectModel.resultSet.sizeCategory: #XS
define view entity ZI_TXO_VH_ADDRTYPE
  as select from ztxo_codelist
{
      @ObjectModel.text.element: [ 'Description' ]
      @Search.defaultSearchElement: true
      @EndUserText.label: 'Tipo de endereço'
  key cast( code as abap.char( 2 ) ) as Code,

      @Search.defaultSearchElement: true
      @Semantics.text: true
      @EndUserText.label: 'Descrição'
      description                    as Description,

      @UI.hidden: true
      sort_no                        as SortNo
}
where
      list_name = 'ADDR_TYPE'
  and is_active = 'X'
