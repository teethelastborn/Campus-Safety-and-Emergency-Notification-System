;; Campus Safety - Crisis Communication Contract
;; Handles crisis communication and family notification

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u500))
(define-constant ERR-MESSAGE-NOT-FOUND (err u501))
(define-constant ERR-TEMPLATE-NOT-FOUND (err u502))
(define-constant ERR-INVALID-PRIORITY (err u503))
(define-constant ERR-CONTACT-NOT-FOUND (err u504))

;; Data Variables
(define-data-var message-counter uint u0)
(define-data-var template-counter uint u0)

;; Data Maps
(define-map crisis-messages uint {
  message-type: (string-ascii 50),
  priority: uint,
  subject: (string-ascii 200),
  content: (string-ascii 1000),
  recipient-groups: (list 10 (string-ascii 50)),
  delivery-channels: (list 5 (string-ascii 20)),
  sent-at: uint,
  sender: principal,
  incident-id: (optional uint),
  alert-id: (optional uint)
})

(define-map message-templates uint {
  template-name: (string-ascii 100),
  message-type: (string-ascii 50),
  subject-template: (string-ascii 200),
  content-template: (string-ascii 1000),
  default-channels: (list 5 (string-ascii 20)),
  created-by: principal,
  created-at: uint
})

(define-map emergency-contacts principal {
  student-id: (string-ascii 50),
  primary-contact: (string-ascii 100),
  secondary-contact: (string-ascii 100),
  relationship: (string-ascii 50),
  phone: (string-ascii 20),
  email: (string-ascii 100),
  preferred-method: (string-ascii 20)
})

(define-map message-delivery {message-id: uint, recipient: (string-ascii 100)} {
  delivery-method: (string-ascii 20),
  delivery-status: (string-ascii 20),
  delivered-at: (optional uint),
  read-at: (optional uint),
  response: (optional (string-ascii 500))
})

(define-map authorized-communicators principal {
  name: (string-ascii 100),
  role: (string-ascii 50),
  permissions: (list 10 (string-ascii 50)),
  active: bool
})

(define-map alerts uint {
  active: bool,
  expiration-time: uint
})

;; Authorization Functions
(define-private (is-authorized-communicator (user principal))
  (or (is-eq user CONTRACT-OWNER)
      (default-to false (get active (map-get? authorized-communicators user)))))

(define-private (is-valid-priority (priority uint))
  ;; replaced &lt;= with native Clarity <= operator
  (and (>= priority u1) (<= priority u5)))

(define-private (is-valid-delivery-status (status (string-ascii 20)))
  (or (is-eq status "pending")
      (is-eq status "sent")
      (is-eq status "delivered")
      (is-eq status "read")
      (is-eq status "failed")))

(define-private (is-alert-active (alert-id uint))
  (match (map-get? alerts alert-id)
    ;; replaced &lt; with native Clarity < operator
    alert (and (get active alert) (< block-height (get expiration-time alert)))
    false))

;; Public Functions

;; Register crisis communicator
(define-public (register-communicator (communicator principal) (name (string-ascii 100)) (role (string-ascii 50)) (permissions (list 10 (string-ascii 50))))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (ok (map-set authorized-communicators communicator {
      name: name,
      role: role,
      permissions: permissions,
      active: true
    }))))

;; Create message template
(define-public (create-template (template-name (string-ascii 100)) (message-type (string-ascii 50)) (subject-template (string-ascii 200)) (content-template (string-ascii 1000)) (default-channels (list 5 (string-ascii 20))))
  (let ((template-id (+ (var-get template-counter) u1)))
    (asserts! (is-authorized-communicator tx-sender) ERR-NOT-AUTHORIZED)

    (map-set message-templates template-id {
      template-name: template-name,
      message-type: message-type,
      subject-template: subject-template,
      content-template: content-template,
      default-channels: default-channels,
      created-by: tx-sender,
      created-at: block-height
    })

    (var-set template-counter template-id)
    (ok template-id)))

;; Send crisis message
(define-public (send-crisis-message (message-type (string-ascii 50)) (priority uint) (subject (string-ascii 200)) (content (string-ascii 1000)) (recipient-groups (list 10 (string-ascii 50))) (delivery-channels (list 5 (string-ascii 20))) (incident-id (optional uint)) (alert-id (optional uint)))
  (let ((message-id (+ (var-get message-counter) u1)))
    (asserts! (is-authorized-communicator tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-valid-priority priority) ERR-INVALID-PRIORITY)

    (map-set crisis-messages message-id {
      message-type: message-type,
      priority: priority,
      subject: subject,
      content: content,
      recipient-groups: recipient-groups,
      delivery-channels: delivery-channels,
      sent-at: block-height,
      sender: tx-sender,
      incident-id: incident-id,
      alert-id: alert-id
    })

    (var-set message-counter message-id)
    (ok message-id)))

;; Register emergency contact
(define-public (register-emergency-contact (student principal) (student-id (string-ascii 50)) (primary-contact (string-ascii 100)) (secondary-contact (string-ascii 100)) (relationship (string-ascii 50)) (phone (string-ascii 20)) (email (string-ascii 100)) (preferred-method (string-ascii 20)))
  (begin
    (asserts! (or (is-eq tx-sender student) (is-authorized-communicator tx-sender)) ERR-NOT-AUTHORIZED)

    (map-set emergency-contacts student {
      student-id: student-id,
      primary-contact: primary-contact,
      secondary-contact: secondary-contact,
      relationship: relationship,
      phone: phone,
      email: email,
      preferred-method: preferred-method
    })

    (ok true)))

;; Update delivery status
(define-public (update-delivery-status (message-id uint) (recipient (string-ascii 100)) (delivery-method (string-ascii 20)) (new-status (string-ascii 20)))
  (let ((delivery-key {message-id: message-id, recipient: recipient}))
    (asserts! (is-authorized-communicator tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-valid-delivery-status new-status) ERR-INVALID-PRIORITY)

    (map-set message-delivery delivery-key {
      delivery-method: delivery-method,
      delivery-status: new-status,
      delivered-at: (if (is-eq new-status "delivered") (some block-height) none),
      read-at: (if (is-eq new-status "read") (some block-height) none),
      response: none
    })

    (ok true)))

;; Record message response
(define-public (record-response (message-id uint) (recipient (string-ascii 100)) (response (string-ascii 500)))
  (let ((delivery-key {message-id: message-id, recipient: recipient})
        (existing-delivery (unwrap! (map-get? message-delivery delivery-key) ERR-MESSAGE-NOT-FOUND)))
    (asserts! (is-authorized-communicator tx-sender) ERR-NOT-AUTHORIZED)

    (map-set message-delivery delivery-key (merge existing-delivery {
      response: (some response),
      read-at: (some block-height)
    }))

    (ok true)))

;; Send family notification
(define-public (send-family-notification (student principal) (template-id uint) (custom-message (string-ascii 500)))
  (let ((contact (unwrap! (map-get? emergency-contacts student) ERR-CONTACT-NOT-FOUND))
        (template (unwrap! (map-get? message-templates template-id) ERR-TEMPLATE-NOT-FOUND))
        (message-id (+ (var-get message-counter) u1)))
    (asserts! (is-authorized-communicator tx-sender) ERR-NOT-AUTHORIZED)

    (map-set crisis-messages message-id {
      message-type: "family-notification",
      priority: u4,
      subject: (get subject-template template),
      content: custom-message,
      recipient-groups: (list "family"),
      delivery-channels: (get default-channels template),
      sent-at: block-height,
      sender: tx-sender,
      incident-id: none,
      alert-id: none
    })

    (var-set message-counter message-id)
    (ok message-id)))

;; Bulk send using template
(define-public (bulk-send-template (template-id uint) (recipient-groups (list 10 (string-ascii 50))) (custom-content (string-ascii 500)))
  (let ((template (unwrap! (map-get? message-templates template-id) ERR-TEMPLATE-NOT-FOUND))
        (message-id (+ (var-get message-counter) u1)))
    (asserts! (is-authorized-communicator tx-sender) ERR-NOT-AUTHORIZED)

    (map-set crisis-messages message-id {
      message-type: (get message-type template),
      priority: u3,
      subject: (get subject-template template),
      content: custom-content,
      recipient-groups: recipient-groups,
      delivery-channels: (get default-channels template),
      sent-at: block-height,
      sender: tx-sender,
      incident-id: none,
      alert-id: none
    })

    (var-set message-counter message-id)
    (ok message-id)))

;; Read-only Functions

;; Get crisis message
(define-read-only (get-crisis-message (message-id uint))
  (map-get? crisis-messages message-id))

;; Get message template
(define-read-only (get-message-template (template-id uint))
  (map-get? message-templates template-id))

;; Get emergency contact
(define-read-only (get-emergency-contact (student principal))
  (map-get? emergency-contacts student))

;; Get delivery status
(define-read-only (get-delivery-status (message-id uint) (recipient (string-ascii 100)))
  (map-get? message-delivery {message-id: message-id, recipient: recipient}))

;; Get communicator info
(define-read-only (get-communicator-info (communicator principal))
  (map-get? authorized-communicators communicator))

;; Get message count
(define-read-only (get-message-count)
  (var-get message-counter))

;; Get template count
(define-read-only (get-template-count)
  (var-get template-counter))

;; Get alert active status
(define-read-only (get-alert-active-status (alert-id uint))
  (is-alert-active alert-id))
