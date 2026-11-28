import { Router, RequestHandler } from "express";
import commissionsController from "../../controllers/commissions/commissions.controller";
import { authenticate } from "../../config/middleware/auth.middleware";
import { uploadSingleImage } from "../../config/middleware/upload.middleware";

const router = Router();

// CREATE commission (customer)
router.post("/", authenticate, commissionsController.createCommission as RequestHandler);

// GET my commissions as customer
router.get("/my/customer", authenticate, commissionsController.getMyCommissionsAsCustomer as RequestHandler);

// GET my commissions as artist
router.get("/my/artist", authenticate, commissionsController.getMyCommissionsAsArtist as RequestHandler);

// GET commission by id
router.get("/:id", authenticate, commissionsController.getCommissionById as RequestHandler);

// GET files for a commission
router.get("/:id/files", authenticate, commissionsController.getCommissionFiles as RequestHandler);

// UPDATE status (artist)
router.patch("/:id/status", authenticate, commissionsController.updateStatus as RequestHandler);

// UPLOAD file (reference/result)
router.post("/:id/files", authenticate, uploadSingleImage, commissionsController.uploadFile as RequestHandler);

export default router;
