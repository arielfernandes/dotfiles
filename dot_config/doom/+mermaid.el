;;; +mermaid.el -*- lexical-binding: t; -*-

(defvar +mermaid-cache-dir (concat doom-cache-dir "mermaid/"))
(defvar +mermaid-puppeteer-config (expand-file-name "mermaid/puppeteer.json" doom-user-dir))
(defvar-local +mermaid-hide-source t)
(defvar-local +mermaid--process nil)

(defun +mermaid--mmdc ()
  (or (executable-find "mmdc")
      (car (last (file-expand-wildcards (expand-file-name "~/.nvm/versions/node/*/bin/mmdc"))))))

(defun +mermaid--command (mmdc)
  ;; mmdc is a node script; run it with the node next to it in case Emacs's PATH lacks nvm.
  (let ((node (expand-file-name "node" (file-name-directory mmdc))))
    (if (file-executable-p node) (list node mmdc) (list mmdc))))

(defun +mermaid--frame ()
  (let ((win (get-buffer-window nil t)))
    (if win (window-frame win) (selected-frame))))

(defun +mermaid--colors (frame)
  (let ((bg (face-background 'default frame t)))
    (list (if (eq (frame-parameter frame 'background-mode) 'dark) "dark" "default")
          (if (and bg (string-prefix-p "#" bg)) bg "transparent"))))

(defun +mermaid--blocks ()
  (let ((case-fold-search t) blocks)
    (save-excursion
      (goto-char (point-min))
      (while (re-search-forward
              "^[ \t]*\\(```\\|~~~\\)[ \t]*mermaid[ \t]*$\\|^[ \t]*#\\+begin_src[ \t]+mermaid\\b.*$"
              nil t)
        (let ((beg (line-beginning-position))
              (body (1+ (line-end-position)))
              (end-re (if (match-beginning 1)
                          "^[ \t]*\\(```\\|~~~\\)[ \t]*$"
                        "^[ \t]*#\\+end_src")))
          (when (re-search-forward end-re nil t)
            (push (list beg (line-end-position)
                        (buffer-substring-no-properties body (line-beginning-position)))
                  blocks)))))
    (nreverse blocks)))

(defun +mermaid--file (src colors)
  (expand-file-name (concat (md5 (concat src (string-join colors " "))) ".png")
                    +mermaid-cache-dir))

(defun +mermaid--clear ()
  (remove-overlays (point-min) (point-max) '+mermaid t))

(defun +mermaid--show (block file)
  (let* ((win (or (get-buffer-window nil t) (selected-window)))
         (img (create-image file nil nil
                            :scale 1.0
                            :max-width (- (window-body-width win t)
                                          (with-selected-window win (line-number-display-width t))
                                          (* 2 (frame-char-width)))
                            :max-height (floor (* 0.9 (window-body-height win t)))))
         (ov (make-overlay (nth 0 block) (nth 1 block) nil t nil)))
    (overlay-put ov '+mermaid t)
    (overlay-put ov 'evaporate t)
    (if +mermaid-hide-source
        (overlay-put ov 'display img)
      (overlay-put ov 'after-string (concat "\n" (propertize " " 'display img))))))

(defun +mermaid--render (pending colors buf)
  (let* ((mmdc (+mermaid--mmdc))
         (dir (make-temp-file "mermaid" t))
         (in (expand-file-name "in.md" dir)))
    (if (not mmdc)
        (message "mermaid: mmdc not found (npm i -g @mermaid-js/mermaid-cli)")
      (make-directory +mermaid-cache-dir t)
      (with-temp-file in
        (dolist (p pending)
          (insert "```mermaid\n" (nth 2 (car p)) "```\n\n")))
      (when (process-live-p +mermaid--process)
        (delete-process +mermaid--process))
      (message "mermaid: rendering %d diagram(s)..." (length pending))
      (setq +mermaid--process
            (make-process
             :name "mermaid"
             :buffer (get-buffer-create " *mermaid*")
             :command (append (+mermaid--command mmdc)
                              (list "-i" in "-o" (expand-file-name "out.md" dir)
                                    "-e" "png" "-s" "2"
                                    "-t" (nth 0 colors) "-b" (nth 1 colors))
                              (when (file-exists-p +mermaid-puppeteer-config)
                                (list "-p" +mermaid-puppeteer-config)))
             :sentinel
             (lambda (proc _event)
               (unless (process-live-p proc)
                 (let ((n 0) (failed 0))
                   (dolist (p pending)
                     (let ((out (expand-file-name (format "out-%d.png" (cl-incf n)) dir)))
                       (if (file-exists-p out)
                           (rename-file out (cdr p) t)
                         (cl-incf failed))))
                   (delete-directory dir t)
                   (when (buffer-live-p buf)
                     (with-current-buffer buf
                       (when +mermaid-preview-mode (+mermaid-refresh t))))
                   (if (> failed 0)
                       (message "mermaid: %d diagram(s) failed, see buffer \" *mermaid*\"" failed)
                     (message "mermaid: done"))))))))))

(defun +mermaid-refresh (&optional no-render)
  "Render mermaid blocks in the current buffer as inline images."
  (interactive)
  (when (display-images-p (+mermaid--frame))
    (+mermaid--clear)
    (let ((colors (+mermaid--colors (+mermaid--frame))) pending)
      (dolist (block (+mermaid--blocks))
        (let ((file (+mermaid--file (nth 2 block) colors)))
          (if (file-exists-p file)
              (+mermaid--show block file)
            (push (cons block file) pending))))
      (when (and pending (not no-render))
        (+mermaid--render (nreverse pending) colors (current-buffer))))))

(defun +mermaid-toggle-source ()
  "Toggle between showing diagrams in place of the source or below it."
  (interactive)
  (setq +mermaid-hide-source (not +mermaid-hide-source))
  (+mermaid-refresh t))

(define-minor-mode +mermaid-preview-mode
  "Show mermaid code blocks as rendered images."
  :lighter " Mmd"
  (if +mermaid-preview-mode
      (progn
        (add-hook 'after-save-hook #'+mermaid-refresh nil t)
        (+mermaid-refresh))
    (remove-hook 'after-save-hook #'+mermaid-refresh t)
    (+mermaid--clear)))

(defun +mermaid-maybe-enable-h ()
  (when (and (display-images-p (+mermaid--frame))
             (save-excursion
               (goto-char (point-min))
               (let ((case-fold-search t))
                 (re-search-forward "^[ \t]*\\(```\\|~~~\\|#\\+begin_src\\)[ \t]*mermaid" nil t))))
    (+mermaid-preview-mode 1)))

(add-hook 'markdown-mode-hook #'+mermaid-maybe-enable-h)
(add-hook 'org-mode-hook #'+mermaid-maybe-enable-h)

(map! :leader
      :desc "Mermaid preview" "t M" #'+mermaid-preview-mode
      :desc "Mermaid source"  "t N" #'+mermaid-toggle-source)
