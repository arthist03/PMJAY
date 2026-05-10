import { X } from 'lucide-react';
import '../styles/global.css';

const Modal = ({ isOpen, onClose, title, children, size }) => {
    if (!isOpen) return null;

    return (
        <div className="modal-backdrop" onClick={onClose}>
            <div className={`modal-content ${size || 'md'}`} onClick={e => e.stopPropagation()}>
                <div className="modal-header">
                    <h2 className="modal-title">{title}</h2>
                    <button className="close-btn" onClick={onClose}>
                        <X size={20} />
                    </button>
                </div>
                <div className="modal-body">
                    {children}
                </div>
            </div>
            <style>{`
        .modal-backdrop {
          position: fixed;
          top: 0;
          left: 0;
          right: 0;
          bottom: 0;
          background-color: rgba(0, 0, 0, 0.5);
          backdrop-filter: blur(4px);
          display: flex;
          align-items: center;
          justify-content: center;
          z-index: 2000;
          animation: fadeIn 0.2s ease-out;
        }

        .modal-content {
          background: var(--bg-surface);
          border-radius: var(--radius-lg);
          width: 95%;
          max-width: var(--modal-width, 500px);
          max-height: 90vh;
          overflow-y: auto;
          box-shadow: var(--shadow-md);
          animation: scaleIn 0.2s ease-out;
        }

        .modal-content.sm { --modal-width: 400px; }
        .modal-content.md { --modal-width: 600px; }
        .modal-content.lg { --modal-width: 850px; }
        .modal-content.xl { --modal-width: 1100px; }

        .modal-header {
          display: flex;
          align-items: center;
          justify-content: space-between;
          padding: var(--spacing-lg);
          border-bottom: 1px solid var(--border-color);
        }

        .modal-title {
          font-size: 1.25rem;
          font-weight: 700;
          margin: 0;
        }

        .close-btn {
          background: none;
          border: none;
          color: var(--text-secondary);
          padding: 4px;
          border-radius: 4px;
          display: flex;
          align-items: center;
          justify-content: center;
        }

        .close-btn:hover {
          background-color: var(--sidebar-hover);
          color: var(--text-main);
        }

        .modal-body {
          padding: var(--spacing-lg);
        }

        @keyframes fadeIn {
          from { opacity: 0; }
          to { opacity: 1; }
        }

        @keyframes scaleIn {
          from { transform: scale(0.95); opacity: 0; }
          to { transform: scale(1); opacity: 1; }
        }
      `}</style>
        </div>
    );
};

export default Modal;
