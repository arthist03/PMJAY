import { useState } from 'react';
import { Menu, X } from 'lucide-react';
import Sidebar from './Sidebar';
import '../styles/global.css';
import appIcon from '../assets/icon.png';

const Layout = ({ children }) => {
    const [isSidebarOpen, setIsSidebarOpen] = useState(false);

    const toggleSidebar = () => {
        setIsSidebarOpen(!isSidebarOpen);
    };

    const closeSidebar = () => {
        setIsSidebarOpen(false);
    };

    return (
        <div className="main-layout">
            {/* Mobile Header with Hamburger Menu */}
            <div className="mobile-header">
                <button className="hamburger-btn" onClick={toggleSidebar}>
                    <Menu size={24} color={'var(--text-main)'} />
                </button>
                <div className="mobile-brand">
                    <img
                        src={appIcon}
                        alt="App Logo"
                        style={{ width: 28, height: 28, objectFit: 'contain', borderRadius: 6 }}
                    />
                    <h1 className="mobile-brand-title">MediPackages</h1>
                </div>
            </div>

            {/* Sidebar with mobile toggle logic */}
            <Sidebar isOpen={isSidebarOpen} onClose={closeSidebar} />

            {/* Overlay for mobile when sidebar is open */}
            {isSidebarOpen && (
                <div className="sidebar-overlay" onClick={closeSidebar}></div>
            )}

            {/* Main Content Area */}
            <main className="main-content">
                {children}
            </main>

            <style>{`
                .mobile-header {
                    display: none;
                }

                .sidebar-overlay {
                    display: none;
                }

                @media (max-width: 768px) {
                    .mobile-header {
                        display: flex;
                        align-items: center;
                        padding: var(--spacing-sm) var(--spacing-md);
                        background: var(--bg-surface);
                        border-bottom: 1px solid var(--border-color);
                        position: sticky;
                        top: 0;
                        z-index: 1000;
                        height: 60px;
                        box-shadow: var(--shadow-sm);
                    }

                    .hamburger-btn {
                        background: transparent;
                        border: none;
                        padding: var(--spacing-xs);
                        margin-right: var(--spacing-md);
                        cursor: pointer;
                        display: flex;
                        align-items: center;
                        justify-content: center;
                    }

                    .mobile-brand {
                        display: flex;
                        align-items: center;
                        gap: var(--spacing-sm);
                    }

                    .mobile-brand-title {
                        font-size: 1.125rem;
                        margin: 0;
                        color: var(--text-main);
                        font-weight: 700;
                    }

                    .sidebar-overlay {
                        display: block;
                        position: fixed;
                        top: 0;
                        left: 0;
                        right: 0;
                        bottom: 0;
                        background: rgba(15, 23, 42, 0.4);
                        backdrop-filter: blur(2px);
                        z-index: 950;
                        animation: fadeIn 0.2s ease-out;
                    }
                }

                @keyframes fadeIn {
                    from { opacity: 0; }
                    to { opacity: 1; }
                }
            `}</style>
        </div>
    );
};

export default Layout;
