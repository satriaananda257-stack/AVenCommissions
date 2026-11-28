import { Response } from "express";
import { AuthRequest } from "../../config/middleware/auth.middleware";
import { db } from "../../config/db";
import { notificationsTable } from "../../config/schema";
import { desc, eq } from "drizzle-orm";

export class NotificationsController {
    // GET all notifications for the logged-in user (newest first)
    getMyNotifications = async (req: AuthRequest, res: Response) => {
        try {
            const userId = req.user!.id;

            const notifications = await db
                .select()
                .from(notificationsTable)
                .where(eq(notificationsTable.userId, userId))
                .orderBy(desc(notificationsTable.createdAt));

            return res.json({
                success: true,
                message: "Notifications retrieved",
                data: { notifications },
            });
        } catch (error) {
            return res.status(500).json({ success: false, message: "Terjadi kesalahan pada server" });
        }
    };

    // MARK ALL as read for the logged-in user
    markAllRead = async (req: AuthRequest, res: Response) => {
        try {
            const userId = req.user!.id;

            await db
                .update(notificationsTable)
                .set({ isRead: true })
                .where(eq(notificationsTable.userId, userId));

            return res.json({ success: true, message: "All notifications marked as read" });
        } catch (error) {
            return res.status(500).json({ success: false, message: "Terjadi kesalahan pada server" });
        }
    };
}

export default new NotificationsController();
