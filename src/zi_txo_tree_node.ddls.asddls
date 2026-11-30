@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Nó da árvore organizacional'
define view entity ZI_TXO_TREE_NODE
  as select from ZI_TXO_TREE_U
  association [0..1] to ZI_TXO_TREE_NODE as _Parent on $projection.ParentId = _Parent.NodeId
{
  key NodeId,
      ParentId,
      NodeType,
      NodeText,
      Code,
      Status,
      _Parent
}
