;; extends

; Upstream marks doc comments before functions, types, vars and consts, but not methods.
(source_file
  (comment)+ @comment.documentation
  .
  (method_declaration))
