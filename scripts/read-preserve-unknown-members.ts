import type { InterfaceDeclaration, TypeAliasDeclaration, Project } from 'ts-morph';

/** Fixed-schema objects edited and replaced in full must retain newer fields. */
export function preservesUnknownMembers(node: InterfaceDeclaration | TypeAliasDeclaration): boolean {
  const declarationDocs = node
    .getJsDocs()
    .filter(doc => !doc.getTags().some(tag => tag.getTagName() === 'module'));
  const tags = declarationDocs
    .flatMap(doc => doc.getTags())
    .filter(tag => tag.getTagName() === 'preserveUnknownMembers');
  if (tags.length === 0) return false;
  if (tags.length !== 1 || (tags[0].getCommentText()?.trim() ?? '') !== '') {
    throw new Error(`${node.getName()}: @preserveUnknownMembers must appear once, without a value`);
  }
  return true;
}

/** Inline union variants share the annotation on their containing alias. */
export function aliasPreservesUnknownMembers(project: Project, name: string): boolean {
  const aliases = project
    .getSourceFiles()
    .map(file => file.getTypeAlias(name))
    .filter((node): node is TypeAliasDeclaration => node !== undefined);
  if (aliases.length === 0) throw new Error(`Type alias ${name} not found`);
  if (aliases.length > 1) {
    throw new Error(
      `Type alias ${name} is defined in multiple files: ${aliases.map(a => a.getSourceFile().getFilePath()).join(', ')}`,
    );
  }
  return preservesUnknownMembers(aliases[0]);
}
