(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-data (err u103))
(define-constant err-already-exists (err u104))

(define-map transcription-orders
  { order-id: uint }
  {
    client: principal,
    transcriber: principal,
    media-hash: (string-ascii 64),
    language: (string-ascii 20),
    duration-minutes: uint,
    timecode-required: bool,
    translation-needed: bool,
    target-language: (string-ascii 20),
    status: (string-ascii 20),
    submitted-at: uint
  }
)

(define-map transcription-output
  { order-id: uint }
  {
    content-hash: (string-ascii 64),
    format: (string-ascii 20),
    word-count: uint,
    completed-at: uint,
    quality-score: uint,
    approved: bool
  }
)

(define-map transcribers
  { transcriber: principal }
  {
    active: bool,
    languages: (string-ascii 200),
    orders-completed: uint,
    avg-quality: uint
  }
)

(define-data-var next-order-id uint u1)
(define-data-var total-orders uint u0)
(define-data-var total-completed uint u0)

(define-public (register-transcriber (languages (string-ascii 200)))
  (begin
    (map-set transcribers
      { transcriber: tx-sender }
      {
        active: true,
        languages: languages,
        orders-completed: u0,
        avg-quality: u0
      }
    )
    (ok true)
  )
)

(define-public (submit-order (media-hash (string-ascii 64)) (language (string-ascii 20)) (duration-minutes uint) (timecode-required bool) (translation-needed bool) (target-language (string-ascii 20)))
  (let
    (
      (order-id (var-get next-order-id))
    )
    (asserts! (> duration-minutes u0) err-invalid-data)
    (map-set transcription-orders
      { order-id: order-id }
      {
        client: tx-sender,
        transcriber: contract-owner,
        media-hash: media-hash,
        language: language,
        duration-minutes: duration-minutes,
        timecode-required: timecode-required,
        translation-needed: translation-needed,
        target-language: target-language,
        status: "pending",
        submitted-at: stacks-block-height
      }
    )
    (var-set next-order-id (+ order-id u1))
    (var-set total-orders (+ (var-get total-orders) u1))
    (ok order-id)
  )
)

(define-public (assign-transcriber (order-id uint) (transcriber principal))
  (let
    (
      (order (unwrap! (map-get? transcription-orders { order-id: order-id }) err-not-found))
      (transcriber-info (unwrap! (map-get? transcribers { transcriber: transcriber }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (get active transcriber-info) err-unauthorized)
    (ok (map-set transcription-orders
      { order-id: order-id }
      (merge order { transcriber: transcriber, status: "assigned" })
    ))
  )
)

(define-public (submit-transcription (order-id uint) (content-hash (string-ascii 64)) (format (string-ascii 20)) (word-count uint))
  (let
    (
      (order (unwrap! (map-get? transcription-orders { order-id: order-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get transcriber order)) err-unauthorized)
    (asserts! (> word-count u0) err-invalid-data)
    (map-set transcription-output
      { order-id: order-id }
      {
        content-hash: content-hash,
        format: format,
        word-count: word-count,
        completed-at: stacks-block-height,
        quality-score: u0,
        approved: false
      }
    )
    (ok (map-set transcription-orders
      { order-id: order-id }
      (merge order { status: "completed" })
    ))
  )
)

(define-public (approve-transcription (order-id uint) (quality-score uint))
  (let
    (
      (order (unwrap! (map-get? transcription-orders { order-id: order-id }) err-not-found))
      (output (unwrap! (map-get? transcription-output { order-id: order-id }) err-not-found))
      (transcriber-info (unwrap! (map-get? transcribers { transcriber: (get transcriber order) }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get client order)) err-unauthorized)
    (asserts! (<= quality-score u100) err-invalid-data)
    (map-set transcription-output
      { order-id: order-id }
      (merge output { quality-score: quality-score, approved: true })
    )
    (map-set transcribers
      { transcriber: (get transcriber order) }
      {
        active: true,
        languages: (get languages transcriber-info),
        orders-completed: (+ (get orders-completed transcriber-info) u1),
        avg-quality: (/ (+ (* (get avg-quality transcriber-info) (get orders-completed transcriber-info)) quality-score) (+ (get orders-completed transcriber-info) u1))
      }
    )
    (var-set total-completed (+ (var-get total-completed) u1))
    (ok true)
  )
)

(define-read-only (get-order (order-id uint))
  (ok (map-get? transcription-orders { order-id: order-id }))
)

(define-read-only (get-output (order-id uint))
  (ok (map-get? transcription-output { order-id: order-id }))
)

(define-read-only (get-transcriber-info (transcriber principal))
  (ok (map-get? transcribers { transcriber: transcriber }))
)

(define-read-only (get-total-completed)
  (ok (var-get total-completed))
)

