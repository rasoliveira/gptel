;;; gptel-litellm.el --- LiteLLM backend for gptel with session affinity -*- lexical-binding: t; -*-

;;; Commentary:

;; An OpenAI-compatible gptel backend for a LiteLLM proxy.
;;
;; - Auth: the default gptel header function is replaced by one that
;;   returns `Authorization' (key from `gptel-api-key-from-auth-source')
;;   and the session header.
;; - Session: every request carries `gptel-session-id' of its chat
;;   buffer in `gptel-litellm-session-header'.  See `gptel-session-id.el'.
;;
;; Usage:
;;   (require 'gptel-litellm)
;;   (setq gptel-backend
;;         (gptel-litellm-make-backend "LiteLLM" :models '(model-a model-b)))

;;; Code:

(require 'gptel)
(require 'gptel-openai)
(require 'gptel-session-id)

(defgroup gptel-litellm nil
  "LiteLLM backend for gptel."
  :group 'gptel)

(defcustom gptel-litellm-session-header "x-litellm-session-id"
  "Name of the HTTP header that carries the conversation session id."
  :type 'string
  :group 'gptel-litellm)

(defun gptel-litellm--header (info)
  "Return the HTTP headers for the request described by INFO.
Includes the bearer token and the session id of the request buffer."
  (let* ((backend (plist-get info :backend))
         (buffer (or (plist-get info :buffer) (current-buffer)))
         ;; The key function reads the host from `gptel-backend'.
         (gptel-backend backend))
    `(("Authorization"
       . ,(concat "Bearer " (gptel--get-api-key (gptel-backend-key backend))))
      (,gptel-litellm-session-header . ,(gptel-session-id buffer)))))

;;;###autoload
(cl-defun gptel-litellm-make-backend
    (name &key models (host "localhost:4000") (protocol "http")
          (endpoint "/v1/chat/completions") (stream t)
          curl-args request-params)
  "Create and register a gptel backend named NAME for a LiteLLM proxy.

MODELS is required: the list of model names (symbols) the proxy serves.
HOST, PROTOCOL and ENDPOINT default to a local proxy on port 4000.
STREAM, CURL-ARGS and REQUEST-PARAMS are passed to `gptel-make-openai'."
  (unless models
    (error "gptel-litellm: :models must list the models the proxy serves"))
  (gptel-make-openai name
    :host host :protocol protocol :endpoint endpoint :stream stream
    :models models :curl-args curl-args :request-params request-params
    :key #'gptel-api-key-from-auth-source
    :header #'gptel-litellm--header))

(provide 'gptel-litellm)
;;; gptel-litellm.el ends here
