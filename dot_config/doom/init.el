(doom! :completion
       (company
        +tng)
       (ivy +fuzzy)

       :ui
       deft
       doom
       doom-quit
       hl-todo
       indent-guides
       modeline
       nav-flash
       ophints
       dashboard
       (popup
        +all
        +defaults)
       vc-gutter
       vi-tilde-fringe
       window-select
       workspaces
       zen
       (treemacs +lsp)

       :editor
       (evil +everywhere)
       file-templates
       (format +onsave)
       rotate-text
       snippets
       word-wrap

       :emacs
       undo
       dired
       electric
       ibuffer
       vc

       :term
       eshell
       vterm

       :checkers
       spell
       grammar
       syntax

       :tools
       debugger
       (docker +lsp)
       editorconfig
       (eval +overlay)
       (lookup
        +docsets
        +dictionary)
       (tree-sitter)
       (lsp
        +peek)
       (magit +forge)
       make
       biblio
       terraform
       direnv

       :lang
       (cc +lsp)
       (yaml +lsp)
       data
       emacs-lisp
       (go +lsp +tree-sitter)
       latex
       markdown
       (org
        +pretty
        +roam
        +journal
        +gnuplot
        +pandoc
        +dragndrop)
       plantuml
       (python
        +pyenv
        +lsp
        +pyright
        +tree-sitter)
       rest
       (rust +lsp +tree-sitter)
       (sh +lsp)

       ;; JavaScript / TypeScript / React
       (javascript
        +lsp
        +tree-sitter)

       ;; (ledger)
       ;; (php +lsp)

       ;; (nix)
       ;; (java +lsp +tree-sitter)

       :email
       (notmuch +org)

       :app
       (rss +org)
       ;; irc

       :config
       (default
        +bindings
        +smartparens))
