# Changelog

## 1.0.1

- The README now adds `@oberon/stdlib` too, which its programs need. The library itself has not changed.

## 1.0.0

- Add `Source`: a module as a tree, with comments that belong to nodes, and every mistake in the grammar at the place where the compiler finds it.
- Add `Source.Tokens`: the tokens of a text with blanks and comments, their places, and what is wrong with them.
- Add the language of 1.3 with `Version13`, and `Newest`: the tags `::hex` and `::base64`, and what is wrong in such a literal.
- Add `Source.Edit`: replace, insert and remove at nodes, with the promise that everything outside stays as it was.
- Add `Source.Names`: what a name means, also in other modules, where a declaration is used, and a renaming that keeps every meaning.
- Add the examples `exports`, `lengths`, `rename`, `where`, `unused` and `argument`.
- Give every group of public numbers its own range: a kind is never equal to a role, a token, a mistake, a meaning or a version.
- Add `Position` for every line with its column, `NodeAtPlace`, `ByteAt` and `PlaceText`.
- Keep the path of each file in `Source.Names`: `PathOf`, and `PlaceOf` for messages.
- Read all comments of a node at once with `Every`, each with the number of its owner and its place there.
- The time grows with the size of a text, not with the square of it, also for a text that somebody wrote to take long.
