import { Node, Project, PropertyAssignment, SyntaxKind } from 'ts-morph';

function unwrapExpression(node: Node | undefined): Node | undefined {
  let current = node;
  while (current) {
    if (
      Node.isParenthesizedExpression(current)
      || Node.isAsExpression(current)
      || Node.isSatisfiesExpression(current)
    ) {
      current = current.getExpression();
      continue;
    }
    return current;
  }
  return undefined;
}

function propertyKeyName(property: PropertyAssignment): string {
  const nameNode = property.getNameNode();
  return Node.isStringLiteral(nameNode) ? nameNode.getLiteralValue() : property.getName();
}

/** Read the release's own sidebar without loading its versioned site config. */
export function readDocSidebarSource(config: string): string {
  const project = new Project({ useInMemoryFileSystem: true });
  const source = project.createSourceFile('config.mts', config);
  const themeInit = unwrapExpression(
    source
      .getDescendantsOfKind(SyntaxKind.PropertyAssignment)
      .find((property) => propertyKeyName(property) === 'themeConfig')
      ?.getInitializer(),
  );
  const theme = themeInit && Node.isObjectLiteralExpression(themeInit) ? themeInit : undefined;
  const property = theme
    ?.getProperties()
    .find(
      (member): member is PropertyAssignment =>
        Node.isPropertyAssignment(member) && propertyKeyName(member) === 'sidebar',
    );
  const initializer = unwrapExpression(property?.getInitializer());
  const sidebar = initializer && Node.isCallExpression(initializer)
    && initializer.getExpression().getText() === 'createVersionedSidebar'
    ? unwrapExpression(initializer.getArguments()[0])
    : initializer;
  if (!sidebar || !Node.isObjectLiteralExpression(sidebar)) {
    throw new Error('Expected themeConfig.sidebar to be an object or createVersionedSidebar(object).');
  }
  return sidebar.getText();
}
